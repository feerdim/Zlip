import 'package:zlip/data/models/bill.dart';

class ParticipantSplit {
  const ParticipantSplit({
    required this.participant,
    required this.itemsSubtotal,
    required this.finalShare,
  });

  final Participant participant;
  final int itemsSubtotal;
  final int finalShare;
}

class SplitResult {
  const SplitResult({
    required this.finalTotal,
    required this.itemsSubtotal,
    required this.collectedTotal,
    required this.splits,
  });

  final int finalTotal;
  final int itemsSubtotal;
  final int collectedTotal;
  final List<ParticipantSplit> splits;

  int get roundingSurplus =>
      finalTotal > 0 && collectedTotal > finalTotal
          ? collectedTotal - finalTotal
          : 0;
}

class SplitEngine {
  const SplitEngine._();

  static int calculateShare({
    required int participantSubtotal,
    required int itemsSubtotal,
    required int finalTotal,
  }) {
    if (finalTotal <= 0 || itemsSubtotal <= 0 || participantSubtotal <= 0) {
      return 0;
    }
    // Exact integer ceiling prevents IEEE-754 float drift on Rupiah amounts.
    return (participantSubtotal * finalTotal + itemsSubtotal - 1) ~/
        itemsSubtotal;
  }

  static SplitResult calculate({
    required List<Participant> participants,
    required List<BillItem> items,
    required int finalTotal,
  }) {
    final subtotalsByParticipant = <String, int>{
      for (final participant in participants) participant.id: 0,
    };

    for (final item in items) {
      final ownerId = item.participantId;
      if (ownerId != null && subtotalsByParticipant.containsKey(ownerId)) {
        subtotalsByParticipant[ownerId] =
            subtotalsByParticipant[ownerId]! + item.totalPrice;
      }
    }

    var itemsSubtotal = 0;
    for (final subtotal in subtotalsByParticipant.values) {
      itemsSubtotal += subtotal;
    }

    var collectedTotal = 0;
    final splits = <ParticipantSplit>[];
    for (final participant in participants) {
      final pSubtotal = subtotalsByParticipant[participant.id]!;
      final share = calculateShare(
        participantSubtotal: pSubtotal,
        itemsSubtotal: itemsSubtotal,
        finalTotal: finalTotal,
      );
      collectedTotal += share;
      splits.add(
        ParticipantSplit(
          participant: participant,
          itemsSubtotal: pSubtotal,
          finalShare: share,
        ),
      );
    }

    return SplitResult(
      finalTotal: finalTotal,
      itemsSubtotal: itemsSubtotal,
      collectedTotal: collectedTotal,
      splits: splits,
    );
  }
}
