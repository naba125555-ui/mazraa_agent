# Clean-room UI rebuild
New implementation in lib/rebuild/workspace.dart: all five navigation roots, account header, availability PATCH, authorized work-scope picker, compact insights with real reporting dates, quick actions, notifications and sync. This replaces the connected hub rather than restyling it.
Remaining: independent replacement of sign-in/onboarding and all transactional/detail screens; existing connected routes remain available during migration to avoid losing server operations. No claim of full 110-image parity. No synthetic production data. Server and main branch unchanged.
Mockups are visual references only: delegation combinations, exact stats, allowed actions and currency must come from server. The clinical toggle uses the actual PATCH /api/agent/availability endpoint. Pending operations must not be deleted or retried with new request IDs. Visual verification and CI required.

Second phase: new auth and theme in lib/rebuild, actual IBM Plex Sans Arabic and Inter bundled with OFL license, new POS grid/cart and checkout with server preview and requestId retry, server-derived stock, prices and payment eligibility. Other detail/list/transaction pages remain on previous connected implementations until independently replaced; no old source deletion yet.

Corrected two unmatched delimiters reported by CI in initial workspace code. Added test for the new cashier route and repeated item taps; latest code still needs CI confirmation.
