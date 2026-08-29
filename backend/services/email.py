from fastapi_mail import FastMail, MessageSchema, ConnectionConfig
import os
from core.logger import get_logger

logger = get_logger("email")

conf = ConnectionConfig(
    MAIL_USERNAME=os.getenv("MAIL_USERNAME"),
    MAIL_PASSWORD=os.getenv("MAIL_PASSWORD"),
    MAIL_FROM=os.getenv("MAIL_FROM"),
    MAIL_SERVER=os.getenv("MAIL_SERVER"),
    MAIL_PORT=int(os.getenv("MAIL_PORT", 587)),
    MAIL_STARTTLS=True,
    MAIL_SSL_TLS=False,
)


async def send_email(
    recipient: str,
    subject: str,
    body: str
):

    message = MessageSchema(
        subject=subject,
        recipients=[recipient],
        body=body,
        subtype="html"
    )

    mail = FastMail(conf)

    try:
        await mail.send_message(message)
    except Exception as e:
        logger.critical(
            "Email sending failed — mail service may be down (to=%s, subject=%s): %s",
            recipient, subject, type(e).__name__, exc_info=True
        )
        raise