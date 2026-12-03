from stem import Signal
from stem.control import Controller
from stem.connection import AuthenticationFailure
from stem.connection import AuthSecurityFailure


TOR_CONTROL_HOST = "127.0.0.1"
TOR_CONTROL_PORT = 9051


def connect_to_tor():
    controller = None

    try:
        controller = Controller.from_port(
            address=TOR_CONTROL_HOST,
            port=TOR_CONTROL_PORT
        )

        controller.authenticate()

        version = controller.get_version()

        return {
            "success": True,
            "version": str(version),
            "message": "Tor ControlPort authentication successful."
        }

    except (AuthenticationFailure, AuthSecurityFailure) as error:
        return {
            "success": False,
            "error": f"Authentication failed: {error}"
        }

    except Exception as error:
        return {
            "success": False,
            "error": str(error)
        }

    finally:
        if controller is not None:
            controller.close()
