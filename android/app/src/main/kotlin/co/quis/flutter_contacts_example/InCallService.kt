package co.quis.flutter_contacts_example

import android.telecom.Call
import android.telecom.InCallService

/**
 * Minimal InCallService required for the app to be eligible as a default dialer. This is a stub
 * implementation for testing blocking functionality only.
 */
class InCallService : InCallService() {
    override fun onCallAdded(call: Call) {
        super.onCallAdded(call)
        // Stub implementation - not handling actual calls
    }

    override fun onCallRemoved(call: Call) {
        super.onCallRemoved(call)
        // Stub implementation - not handling actual calls
    }
}
