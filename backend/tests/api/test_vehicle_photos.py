"""Car photos through the shared toolkit's storage (#204; US-02, US-19)."""

import pytest

from app.core import toolkit

V = "/api/v1"
ALMERA = {
    "make": "Nissan",
    "model": "Almera",
    "model_year": 2016,
    "powertrain": "petrol",
    "odometer_km": 98000,
}
JPEG = b"\xff\xd8\xff\xe0" + b"0" * 100
PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 100


class FakeStorage:
    def __init__(self):
        self.files: dict[str, tuple[bytes, str]] = {}

    def put_file(self, name, data, ctype):
        self.files[name] = (data, ctype)

    def get_file(self, name):
        return self.files[name][0]

    def delete_file(self, name):
        self.files.pop(name, None)


@pytest.fixture
def storage(monkeypatch):
    fake = FakeStorage()
    for fn in ("put_file", "get_file", "delete_file"):
        monkeypatch.setattr(toolkit, fn, getattr(fake, fn))
    return fake


def driver(client, email="ama@example.com"):
    res = client.post(
        f"{V}/auth/register",
        json={"full_name": "Ama", "email": email, "password": "Demo-pass-2026"},
    )
    auth = {"Authorization": f"Bearer {res.json()['access_token']}"}
    car = client.post(f"{V}/vehicles", json=ALMERA, headers=auth).json()
    return auth, car["id"]


def put(client, auth, vid, data, ctype="image/jpeg"):
    return client.put(
        f"{V}/vehicles/{vid}/photo", content=data, headers={**auth, "Content-Type": ctype}
    )


def test_upload_show_replace_and_remove(client, storage):
    auth, vid = driver(client)
    assert client.get(f"{V}/vehicles/{vid}", headers=auth).json()["photo_updated_at"] is None
    assert client.get(f"{V}/vehicles/{vid}/photo", headers=auth).status_code == 404

    res = put(client, auth, vid, JPEG)
    assert res.status_code == 200, res.text
    assert res.json()["photo_updated_at"] is not None
    (key,) = storage.files
    assert key.startswith(f"vehicles/{vid}/") and key.endswith(".jpg")

    img = client.get(f"{V}/vehicles/{vid}/photo", headers=auth)
    assert img.content == JPEG and img.headers["content-type"] == "image/jpeg"
    assert img.headers["cache-control"] == "private, max-age=86400"

    put(client, auth, vid, PNG, ctype="image/jpeg")  # type comes from the bytes, not the header
    (key2,) = storage.files  # the old photo was deleted
    assert key2 != key and key2.endswith(".png")

    res = client.delete(f"{V}/vehicles/{vid}/photo", headers=auth)
    assert res.json()["photo_updated_at"] is None and storage.files == {}


def test_photos_are_private_to_the_owner(client, storage):
    auth, vid = driver(client)
    put(client, auth, vid, JPEG)
    other, _ = driver(client, "kofi@example.com")
    assert client.get(f"{V}/vehicles/{vid}/photo", headers=other).status_code == 404
    assert put(client, other, vid, JPEG).status_code == 404
    assert client.get(f"{V}/vehicles/{vid}/photo").status_code == 401


def test_rejects_non_images_and_big_files(client, storage):
    auth, vid = driver(client)
    res = put(client, auth, vid, b"<html>not a photo</html>")
    assert res.status_code == 415 and res.json()["error"]["code"] == "unsupported_photo"
    res = put(client, auth, vid, JPEG + b"0" * 5_000_000)
    assert res.status_code == 413 and res.json()["error"]["code"] == "photo_too_large"
    assert storage.files == {}


def test_a_non_numeric_content_length_is_400_not_500(client, storage):
    auth, vid = driver(client)
    res = client.put(
        f"{V}/vehicles/{vid}/photo",
        content=JPEG,
        headers={**auth, "Content-Type": "image/jpeg", "Content-Length": "lots"},
    )
    assert res.status_code == 400 and res.json()["error"]["code"] == "invalid_content_length"


def test_deleting_the_car_deletes_its_photo(client, storage):
    auth, vid = driver(client)
    put(client, auth, vid, JPEG)
    assert client.delete(f"{V}/vehicles/{vid}", headers=auth).status_code == 204
    assert storage.files == {}


def test_deleting_driver_account_removes_only_its_photos(client, storage):
    auth, vid = driver(client)
    other, other_vid = driver(client, "kofi@example.com")
    assert put(client, auth, vid, JPEG).status_code == 200
    assert put(client, other, other_vid, PNG).status_code == 200
    owned_key, other_key = storage.files

    response = client.request(
        "DELETE",
        f"{V}/auth/me",
        headers=auth,
        json={"password": "Demo-pass-2026", "mode": "immediate"},
    )

    assert response.status_code == 200, response.text
    assert response.json()["status"] == "deleted"
    assert owned_key not in storage.files
    assert set(storage.files) == {other_key}
    assert client.get(f"{V}/vehicles/{other_vid}/photo", headers=other).content == PNG


def test_without_storage_configured_upload_is_503(client):
    auth, vid = driver(client)  # no fake: TOOLKIT_APP_ID is unset in tests
    res = put(client, auth, vid, JPEG)
    assert res.status_code == 503 and res.json()["error"]["code"] == "storage_unavailable"
