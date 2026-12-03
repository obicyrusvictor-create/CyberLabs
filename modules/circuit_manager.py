from stem import Signal
from stem.control import Controller


TOR_HOST = "127.0.0.1"
TOR_PORT = 9051


def request_new_circuit():

    try:
        with Controller.from_port(
            address=TOR_HOST,
            port=TOR_PORT
        ) as controller:

            controller.authenticate()

            if not controller.is_newnym_available():
                wait = controller.get_newnym_wait()

                return {
                    "success": False,
                    "message": f"NEWNYM unavailable. Wait approximately {wait:.1f} seconds."
                }

            controller.signal(Signal.NEWNYM)

            return {
                "success": True,
                "message": "Tor accepted the NEWNYM signal."
            }

    except Exception as error:

        return {
            "success": False,
            "message": str(error)
        }
