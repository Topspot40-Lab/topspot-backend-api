from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Cookie, HTTPException
from pydantic import BaseModel
from sqlalchemy import text
from sqlmodel import Session

from backend.database import engine
from backend.state.playback_runtime import account_identity_from_token

router = APIRouter(prefix="/campaign", tags=["campaign"])


class FirstPlayRequest(BaseModel):
    event: Literal["first_play"]


@router.post("/first-play")
def record_first_play(
    observation: FirstPlayRequest,
    access_token: str | None = Cookie(None),
) -> dict[str, bool]:
    account = account_identity_from_token(access_token)
    if account is None:
        raise HTTPException(status_code=401, detail="An account is required")

    with Session(engine) as session:
        recorded = session.execute(
            text("""
                insert into public.campaign_first_plays (user_id)
                select id from public.topspot_users where id = :user_id
                on conflict (user_id) do nothing
                returning user_id
            """),
            {"user_id": UUID(account.removeprefix("user:"))},
        ).first()
        session.commit()

    return {"recorded": recorded is not None}
