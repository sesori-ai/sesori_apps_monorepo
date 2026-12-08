import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const calculator = TaskRunFoldCalculator();

  TaskRunFoldInput run({required String id, required int createdAt, String taskId = "daily", bool keepsRow = false}) =>
      (sessionId: id, taskId: taskId, createdAt: createdAt, keepsRow: keepsRow);

  test("the newest run stands for its task and the older settled runs fold into it", () {
    final folds = calculator.fold(
      runs: [
        run(id: "r1", createdAt: 10),
        run(id: "r3", createdAt: 30),
        run(id: "busy", createdAt: 25, keepsRow: true),
        run(id: "w1", createdAt: 5, taskId: "weekly"),
        run(id: "r2", createdAt: 20),
      ],
    );

    expect(
      {for (final MapEntry(:key, :value) in folds.entries) key: (value.taskId, value.foldedIds.join(","))},
      {
        "r3": ("daily", "r1,r2"),
        "w1": ("weekly", ""),
      },
    );
  });

  test("a tie in creation goes to the greater id", () {
    final folds = calculator.fold(
      runs: [
        run(id: "a", createdAt: 1),
        run(id: "b", createdAt: 1),
      ],
    );

    expect(folds.keys, ["b"]);
  });
}
