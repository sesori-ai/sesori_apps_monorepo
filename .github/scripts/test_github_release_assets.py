import io
import unittest
from unittest import mock
from urllib.error import HTTPError

import github_release_assets


def not_found() -> HTTPError:
    return HTTPError("https://example.test/a", 404, "Not Found", {}, None)


class PublicSha256Test(unittest.TestCase):
    def test_retries_a_404_until_the_asset_is_public(self) -> None:
        with mock.patch.object(github_release_assets, "urlopen",
                               side_effect=[not_found(), not_found(), io.BytesIO(b"abc")]) as opener, \
                mock.patch.object(github_release_assets.time, "sleep"):
            digest = github_release_assets.public_sha256(url="https://example.test/a")
        self.assertEqual(digest, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        self.assertEqual(opener.call_count, 3)

    def test_gives_up_after_the_last_attempt(self) -> None:
        with mock.patch.object(github_release_assets, "urlopen", side_effect=not_found()), \
                mock.patch.object(github_release_assets.time, "sleep"):
            with self.assertRaises(HTTPError):
                github_release_assets.public_sha256(url="https://example.test/a", attempts=2)


if __name__ == "__main__":
    unittest.main()
