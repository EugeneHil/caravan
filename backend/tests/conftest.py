import pytest
from fastapi.testclient import TestClient

from app.main import app, reset_state


@pytest.fixture
def client():
    reset_state()
    return TestClient(app)
