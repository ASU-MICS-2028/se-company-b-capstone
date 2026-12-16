import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.core.db import create_all, get_db
from app.main import app


@pytest.fixture
def client(tmp_path):
    """TestClient backed by a throwaway SQLite file."""
    engine = create_engine(f"sqlite:///{tmp_path / 'test.db'}")
    create_all(engine)
    TestSession = sessionmaker(bind=engine, autoflush=False)  # as SessionLocal

    def override_get_db():
        with TestSession() as session:
            yield session

    app.dependency_overrides[get_db] = override_get_db
    yield TestClient(app)
    app.dependency_overrides.clear()
    engine.dispose()


@pytest.fixture(autouse=True)
def _no_sign_up_codes(monkeypatch):
    """Most tests sign up and carry on; test_verification.py turns codes back on."""
    from app.core.config import get_settings

    monkeypatch.setattr(get_settings(), "require_verification", False)
