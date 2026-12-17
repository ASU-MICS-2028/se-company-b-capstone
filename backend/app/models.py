"""Import every module's models so they register on Base.metadata."""

from app.modules.assistant.models import *  # noqa: F403
from app.modules.auth.models import *  # noqa: F403
from app.modules.devices.models import *  # noqa: F403
from app.modules.invites.models import *  # noqa: F403
from app.modules.job_requests.models import *  # noqa: F403
from app.modules.mechanics.models import *  # noqa: F403
from app.modules.reminders.models import *  # noqa: F403
from app.modules.service_logs.models import *  # noqa: F403
from app.modules.staff.models import *  # noqa: F403
from app.modules.ussd.models import *  # noqa: F403
from app.modules.vehicles.models import *  # noqa: F403
