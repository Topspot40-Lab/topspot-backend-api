from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Cookie, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlmodel import Session

from backend.database import engine
from backend.state.playback_runtime import account_identity_from_token

router = APIRouter(prefix="/campaign", tags=["campaign"])


class DocuseriesMilestone(BaseModel):
    event: Literal["first_play", "program_completed"]
    story_slug: str = Field(min_length=1, max_length=120)
    playback_id: UUID


@router.post("/docuseries-event")
def record_docuseries_milestone(
        milestone: DocuseriesMilestone,
        access_token: str | None = Cookie(None),
):
    account = account_identity_from_token(access_token)
    if account is None:
        raise HTTPException(status_code=401, detail="An account is required")

    # Record the browser-observed audio milestone only for an existing program.
    # PostgreSQL arbitrates concurrent first plays across devices and tabs.
    with Session(engine) as session:
        inserted = session.exec(
            text("""
                insert into public.campaign_playback_receipts
                    (user_id, event, playback_id, story_slug)
                select :user_id, :event, :playback_id, story.slug
                from public.music_docuseries story
                where story.slug = :slug and story.is_active
                on conflict do nothing
                returning playback_id
            """),
            params={
                "user_id": UUID(account.removeprefix("user:")),
                "event": milestone.event,
                "playback_id": milestone.playback_id,
                "slug": milestone.story_slug,
            },
        ).first()
        session.commit()

    return {"recorded": inserted is not None}
