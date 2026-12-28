# Proves that no release step can run before the one approval at the start of Submit Release, and that nothing else
# reaches the store keys or npm without it. Reads the workflow files only; run with: ruby test_release_approval.rb
require 'minitest/autorun'
require 'yaml'

class ReleaseApprovalTest < Minitest::Test
  WORKFLOWS = File.expand_path('../workflows', __dir__)
  STORE_KEY = /\bsecrets\b[^}]*(APP_STORE_CONNECT|APPLE_TEAM_ID|GOOGLE_PLAY|METADATA_REPO_TOKEN)/.freeze
  STATUS_FUNCTION = /\b(always|success|failure|cancelled)\s*\(/i.freeze

  def load(name)
    text = File.read(File.join(WORKFLOWS, name))
    YAML.respond_to?(:unsafe_load) ? YAML.unsafe_load(text) : YAML.load(text)
  end

  def all
    @all ||= Dir.children(WORKFLOWS).grep(/\.ya?ml\z/).map { |name| [name, load(name)] }.to_h
  end

  # YAML 1.1 reads the key `on` as true.
  def triggers(workflow)
    on = workflow.key?('on') ? workflow['on'] : workflow[true]
    on.is_a?(Hash) ? on.keys : Array(on)
  end

  # GitHub ignores the case of environment names.
  def environment(job)
    value = job['environment']
    (value.is_a?(Hash) ? value['name'] : value)&.downcase
  end

  def condition(job)
    job['if'].to_s.gsub(/\s+/, ' ').strip.sub(/\A\$\{\{(.*)\}\}\z/, '\1').strip
  end

  # Splits on `operator` outside parentheses.
  def split(expression, operator)
    depth = 0
    parts = ['']
    expression.scan(/'[^']*'|&&|\|\||./) do |token|
      depth += 1 if token == '('
      depth -= 1 if token == ')'
      token == operator && depth.zero? ? parts << '' : parts.last << token
    end
    parts.map(&:strip)
  end

  # A job is skipped with its `needs` unless its condition calls a status function. Then only an explicit
  # `needs.X.result == 'success'` that nothing can bypass keeps it behind X.
  def required_jobs(job)
    needs = Array(job['needs'])
    text = condition(job)
    return needs unless text.match?(STATUS_FUNCTION)
    return [] if split(text, '||').length > 1

    split(text, '&&').map { |part| part[/\Aneeds\.([\w-]+)\.result == 'success'\z/, 1] }.compact & needs
  end

  def ungated(jobs, root)
    gated = [root]
    loop do
      more = jobs.keys.reject { |name| gated.include?(name) || (required_jobs(jobs[name]) & gated).empty? }
      return jobs.keys - gated if more.empty?

      gated += more
    end
  end

  def users_of(environment_name)
    all.flat_map do |file, workflow|
      workflow['jobs'].select { |_, job| environment(job).to_s.include?(environment_name) }.keys.map { |job| [file, job] }
    end
  end

  def test_submit_release_waits_for_the_approval
    workflow = all.fetch('submit-release.yml')
    approve = workflow['jobs'].fetch('approve')
    assert_equal ['workflow_dispatch'], triggers(workflow)
    assert_equal 'release-approval', environment(approve)
    assert_equal 'Approve release · v${{ needs.resolve.outputs.version }} · ${{ needs.resolve.outputs.commit_sha }}',
                 approve['name']
    assert_nil approve['if']
    assert_equal 'resolve', approve['needs']
    refute approve.key?('continue-on-error')
    assert_equal ['resolve'], ungated(workflow['jobs'], 'approve'), 'Other jobs could run without the approval'

    # The approval names what resolve picked, so resolve comes first and must not be able to change anything.
    resolve = workflow['jobs'].fetch('resolve')
    assert_equal({ 'contents' => 'read' }, resolve['permissions'])
    assert_nil resolve['environment']
    refute_match(/\bsecrets\b/, resolve.to_s)
  end

  def test_only_the_real_main_branch_counts
    # A tag may be called origin/main, and git prefers it to the branch.
    files = Dir.glob(File.join(WORKFLOWS, '*.yml')) + Dir.glob(File.join(__dir__, '*.py'))
    assert_empty files.select { |file| File.read(file).match?(%r{--is-ancestor.*(?<!refs/remotes/)origin/main}) }
  end

  def test_a_rerun_of_an_old_run_cannot_put_an_older_version_back
    [%w[submit-release.yml submit-ios], %w[submit-release.yml submit-android], %w[submit-release.yml release],
     %w[desktop-update-feed.yml publish]].each do |file, name|
      steps = all.fetch(file)['jobs'].fetch(name)['steps']
      guard = steps.index { |step| step['uses'] == './.github/actions/require-newest-release' }
      refute_nil guard, "#{file}: #{name} needs the check"
      before = steps[0...guard].map { |step| step['uses'].to_s }
      assert_empty before.grep_v(%r{\A(actions/(checkout|create-github-app-token)@.*)?\z}), "#{name} checks too late"
      assert_includes [nil, "inputs.channel == 'stable'"], steps[guard]['if']
    end
  end

  def test_an_unprotected_approval_environment_stops_the_run
    [['submit-release.yml', 'approve'], ['bridge-npm-publish.yml', 'approve']].each do |file, name|
      step = all.fetch(file)['jobs'].fetch(name)['steps'].fetch(0)
      assert_includes step['run'], 'required_reviewers'
      refute step.key?('continue-on-error')
      refute step.key?('if')
    end
  end

  # Internal builds use the keys in store-beta, which only allow test builds.
  INTERNAL = [
    %w[_reusable-android-internal.yml deploy], %w[_reusable-ios-testflight.yml deploy],
    %w[_reusable-next-build-number.yml compute]
  ].freeze
  APK_DOWNLOAD = %w[android-release-apk.yml attach].freeze

  # Internal builds and the APK download need no approval. They run from main only and publish nothing to users: these
  # are the only store commands they may run.
  UNAPPROVED = {
    %w[_reusable-android-internal.yml deploy] => %w[deploy_internal],
    %w[_reusable-ios-testflight.yml deploy] => %w[deploy_testflight],
    %w[_reusable-next-build-number.yml compute] => %w[next_build_number next_version_code],
    APK_DOWNLOAD => %w[download_universal_apk]
  }.freeze

  def test_only_known_jobs_use_the_store_keys
    approved = [
      %w[bridge-npm-publish.yml publish-platform], %w[bridge-npm-publish.yml publish-wrapper],
      ['publish-firebase-analytics-release-cutoff.yml', all['publish-firebase-analytics-release-cutoff.yml']['jobs'].keys.first],
      %w[submit-release.yml check-builds], %w[submit-release.yml submit-android], %w[submit-release.yml submit-ios],
      %w[submit-release.yml tag-metadata]
    ]
    assert_equal [*approved, APK_DOWNLOAD].sort, users_of('store-production').sort
    assert_equal INTERNAL.sort, users_of('store-beta').sort
    assert_equal [*INTERNAL, APK_DOWNLOAD].sort, UNAPPROVED.keys.sort

    # Nowhere else may a caller's input choose the environment.
    assert_empty users_of('${{')
  end

  def test_the_store_keys_are_read_only_in_their_environments
    all.each do |file, workflow|
      refute_match STORE_KEY, workflow['env'].to_s, file
      workflow['jobs'].each do |name, job|
        next if job.key?('uses') || %w[store-production store-beta].include?(environment(job))

        refute_match STORE_KEY, job.to_s, "#{file}: #{name} needs a store environment"
      end
    end
  end

  def test_jobs_without_an_approval_publish_nothing_to_users
    UNAPPROVED.each do |(file, name), lanes|
      job = all.fetch(file)['jobs'].fetch(name)
      refute_equal 'write', job.dig('permissions', 'id-token')
      assert_equal lanes, fastlane_lanes(job)
    end
  end

  # What follows the word fastlane in a command, however it is started; messages and paths don't count.
  def fastlane_lanes(job)
    job['steps'].flat_map { |step| step['run'].to_s.gsub(/echo "[^"]*"/, '').scan(/\bfastlane\s+(\S+)/).flatten }
  end

  def test_the_check_finds_every_way_to_start_fastlane
    runs = ['bundle exec fastlane one', 'fastlane two', "cd x && ./bin/fastlane ios three", "echo \"fastlane four failed\"",
            'rm fastlane/key.json']
    assert_equal %w[one two ios], fastlane_lanes({ 'steps' => runs.map { |run| { 'run' => run } } })
  end

  def test_the_analytics_cutoff_runs_only_inside_submit_release
    file = 'publish-firebase-analytics-release-cutoff.yml'
    assert_equal ['workflow_call'], triggers(all.fetch(file))
    callers = all.flat_map do |name, workflow|
      workflow['jobs'].values.select { |job| job['uses'].to_s.end_with?(file) }.map { name }
    end
    assert_equal ['submit-release.yml'], callers
  end

  def test_the_release_approval_is_used_only_by_the_approve_jobs
    assert_equal [%w[bridge-npm-publish.yml approve], %w[submit-release.yml approve]],
                 users_of('release-approval').sort
  end

  def test_npm_publishes_only_after_an_approval
    workflow = all.fetch('bridge-npm-publish.yml')
    jobs = workflow['jobs']
    assert_equal ['workflow_dispatch'], triggers(workflow)
    assert_equal 'release-approval', environment(jobs['approve'])
    assert_equal "needs.gate.outputs.proceed == 'true' && needs.gate.outputs.approved != 'true'",
                 condition(jobs['approve'])
    assert_equal %w[gate approve], jobs['publish-platform']['needs']
    assert_equal "always() && needs.gate.result == 'success' && needs.gate.outputs.proceed == 'true' && " \
                 "(needs.approve.result == 'success' || " \
                 "(needs.approve.result == 'skipped' && needs.gate.outputs.approved == 'true'))",
                 condition(jobs['publish-platform'])
    assert_equal %w[gate approve], ungated(jobs, 'publish-platform')
    assert_equal 'Approve npm publish · ${{ needs.gate.outputs.tag }} · ${{ needs.gate.outputs.commit }}',
                 jobs['approve']['name']
    %w[publish-platform publish-wrapper].each do |name|
      assert_equal '${{ needs.gate.outputs.commit }}', jobs[name]['steps'][0]['with']['ref']
    end
    publishing = jobs.select { |_, job| job.dig('permissions', 'id-token') == 'write' }.keys
    assert_equal %w[publish-platform publish-wrapper], publishing
    assert_nil workflow['permissions']['id-token']
  end

  def test_the_check_finds_a_job_that_skips_the_approval
    jobs = {
      'approve' => {},
      'plain' => { 'needs' => 'approve' },
      'chained' => { 'needs' => %w[plain other], 'if' => "always() && needs.plain.result == 'success'" },
      'other' => {},
      'always' => { 'needs' => 'approve', 'if' => 'always()' },
      'either' => { 'needs' => 'approve', 'if' => "always() && needs.approve.result == 'success' || inputs.force" },
      'skipped' => { 'needs' => 'approve', 'if' => "!cancelled() && needs.approve.result != 'failure'" },
      'success' => { 'needs' => 'approve', 'if' => 'success() || inputs.force' },
      'nested' => { 'needs' => 'approve', 'if' => "always() && (needs.approve.result == 'success' || inputs.force)" }
    }
    assert_equal %w[other always either skipped success nested], ungated(jobs, 'approve')
  end
end
