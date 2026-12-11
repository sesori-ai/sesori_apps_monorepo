"""Bounded GitHub calls and anonymous public-byte verification for release publishers."""

import hashlib
import subprocess
import time
from urllib.error import HTTPError
from urllib.request import urlopen


def github(*, arguments: list[str]) -> str:
    return subprocess.run(["gh", *arguments], check=True, stdout=subprocess.PIPE,
                          text=True, timeout=300).stdout


def public_sha256(*, url: str, attempts: int = 6, delay_seconds: float = 10) -> str:
    # Deliberately no GH_TOKEN/Authorization: prove ordinary public retrieval.
    # A just-uploaded asset can 404 publicly for a short while, so 404s are retried.
    for attempt in range(1, attempts + 1):
        try:
            digest = hashlib.sha256()
            with urlopen(url, timeout=60) as response:
                while chunk := response.read(1024 * 1024):
                    digest.update(chunk)
            return digest.hexdigest()
        except HTTPError as error:
            if error.code != 404 or attempt == attempts:
                raise
            time.sleep(delay_seconds * attempt)
    raise AssertionError("unreachable")
