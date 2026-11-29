import '../../models/confession_models.dart';

/// Represents a member's own private turn state — NEVER exposes other attendees' names
/// and NEVER makes misleading minute estimates.
enum MemberQueuePhase {
  notRegistered,
  waitlisted,
  plannedNotArrived,
  arrivedWaiting,
  onePersonAhead,
  nextImmediately,
  confessedDone,
  sessionEndedOrCancelled,
}

class MemberTurnSnapshot {
  final MemberQueuePhase phase;
  final int peopleAhead;
  final int myArrivalTicket;
  final bool shouldFireNearTurnAlert;
  final String alertReason; // '' | 'one_ahead' | 'next_now'

  const MemberTurnSnapshot({
    required this.phase,
    required this.peopleAhead,
    required this.myArrivalTicket,
    required this.shouldFireNearTurnAlert,
    required this.alertReason,
  });
}

/// Pure, deterministic queue logic for «نبّهني لما يقرب دوري».
///
/// Key invariants:
/// 1) Only physically arrived (`attendanceStage == 'arrived'`), confirmed, non-confessed
///    attendees count in the active waiting line (`arrivedTicketNumbers`).
/// 2) When exactly 1 arrived person is ahead (`peopleAhead == 1`) OR the user becomes
///    immediately next (`peopleAhead == 0`, e.g. because someone ahead cancelled),
///    and `notifyNearTurn == true` and `!nearTurnAlertSent`, emit alert ONCE.
/// 3) Never emit stale alerts if `session.isCancelled || session.isEnded`.
/// 4) Never estimate minutes.
class ConfessionQueueEngine {
  static const String lockScreenSafeTitle = 'أرثوذكسيا';
  static const String lockScreenSafeBody = 'عندك تحديث بخصوص موعدك';

  /// Evaluates ONLY the signed-in member's own turn state from anonymous
  /// `session.arrivedTicketNumbers` + the member's own `ConfessionAttendee` doc.
  static MemberTurnSnapshot evaluateForMember({
    required ConfessionSession session,
    required ConfessionAttendee? myAttendance,
  }) {
    if (session.isCancelled || session.isEnded) {
      return const MemberTurnSnapshot(
        phase: MemberQueuePhase.sessionEndedOrCancelled,
        peopleAhead: 0,
        myArrivalTicket: 0,
        shouldFireNearTurnAlert: false,
        alertReason: '',
      );
    }

    if (myAttendance == null || myAttendance.status == 'cancelled') {
      return const MemberTurnSnapshot(
        phase: MemberQueuePhase.notRegistered,
        peopleAhead: 0,
        myArrivalTicket: 0,
        shouldFireNearTurnAlert: false,
        alertReason: '',
      );
    }

    if (myAttendance.confessed) {
      return MemberTurnSnapshot(
        phase: MemberQueuePhase.confessedDone,
        peopleAhead: 0,
        myArrivalTicket: myAttendance.arrivalNumber,
        shouldFireNearTurnAlert: false,
        alertReason: '',
      );
    }

    if (myAttendance.status == 'waitlist') {
      return const MemberTurnSnapshot(
        phase: MemberQueuePhase.waitlisted,
        peopleAhead: 0,
        myArrivalTicket: 0,
        shouldFireNearTurnAlert: false,
        alertReason: '',
      );
    }

    // Confirmed intent («هحضر») but has NOT yet checked in as physically arrived («وصلت»)
    if (!myAttendance.hasArrived || myAttendance.arrivalNumber <= 0) {
      return const MemberTurnSnapshot(
        phase: MemberQueuePhase.plannedNotArrived,
        peopleAhead: 0,
        myArrivalTicket: 0,
        shouldFireNearTurnAlert: false,
        alertReason: '',
      );
    }

    final myTicket = myAttendance.arrivalNumber;
    // Active waiting queue = sorted unique arrived ticket numbers strictly present in session
    final activeTickets = session.arrivedTicketNumbers.toSet().toList()..sort();
    // Tickets strictly ahead of me (smaller arrival ticket still waiting / inside)
    final ahead = activeTickets.where((t) => t < myTicket).length;

    final MemberQueuePhase phase;
    String reason = '';
    if (ahead == 0) {
      phase = MemberQueuePhase.nextImmediately;
      reason = 'next_now';
    } else if (ahead == 1) {
      phase = MemberQueuePhase.onePersonAhead;
      reason = 'one_ahead';
    } else {
      phase = MemberQueuePhase.arrivedWaiting;
    }

    final eligible = myAttendance.notifyNearTurn &&
        !myAttendance.nearTurnAlertSent &&
        (ahead == 1 || ahead == 0);

    return MemberTurnSnapshot(
      phase: phase,
      peopleAhead: ahead,
      myArrivalTicket: myTicket,
      shouldFireNearTurnAlert: eligible,
      alertReason: eligible ? reason : '',
    );
  }

  /// For Abouna's queue-advance step: returns the ordered list of arrived waiting
  /// attendees (excluding cancelled & already confessed) and identifies every attendee
  /// who just became eligible for their ONE-TIME near-turn notification.
  static List<ConfessionAttendee> orderedArrivedWaiting(
    List<ConfessionAttendee> allAttendees,
  ) {
    final arrived = allAttendees
        .where(
          (a) =>
              a.status == 'confirmed' &&
              a.hasArrived &&
              a.arrivalNumber > 0 &&
              !a.confessed,
        )
        .toList();
    arrived.sort((a, b) {
      final cmp = a.arrivalNumber.compareTo(b.arrivalNumber);
      if (cmp != 0) return cmp;
      return a.queueNumber.compareTo(b.queueNumber);
    });
    return arrived;
  }

  /// Given the ordered arrived waiting list AFTER advancing or cancelling, returns
  /// attendees who now have 0 or 1 people ahead AND opted into `notifyNearTurn`
  /// AND have NOT already received an alert (`!nearTurnAlertSent`).
  static List<({ConfessionAttendee attendee, String reason})> findNewlyAlertable({
    required ConfessionSession session,
    required List<ConfessionAttendee> remainingArrivedWaiting,
  }) {
    if (session.isCancelled || session.isEnded) return const [];
    final hits = <({ConfessionAttendee attendee, String reason})>[];
    for (int i = 0; i < remainingArrivedWaiting.length && i <= 1; i++) {
      final a = remainingArrivedWaiting[i];
      if (a.notifyNearTurn && !a.nearTurnAlertSent) {
        hits.add((
          attendee: a,
          reason: i == 0 ? 'next_now' : 'one_ahead',
        ));
      }
    }
    return hits;
  }
}
