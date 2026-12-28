import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/colors.dart';

class VotingPollWidget extends StatefulWidget {
  final String userId;
  final bool isParent;

  const VotingPollWidget({
    super.key,
    required this.userId,
    required this.isParent,
  });

  @override
  State<VotingPollWidget> createState() => _VotingPollWidgetState();
}

class _VotingPollWidgetState extends State<VotingPollWidget> {
  String? _votedOptionId;
  bool _isLoadingLocal = true;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Static fallback options in case firestore is not seeded yet
  final List<Map<String, String>> _optionsList = [
    {
      'id': 'avatars',
      'titleSk': 'Viac účesov a oblečenia pre avatarov 👗',
      'titleEn': 'More hairstyles & clothes for avatars 👗',
    },
    {
      'id': 'sounds',
      'titleSk': 'Veselé zvuky a fanfáry pri splnení 🎵',
      'titleEn': 'Fun sounds & fanfares upon completion 🎵',
    },
    {
      'id': 'wheel',
      'titleSk': 'Koleso šťastia pre náhodné priraďovanie úloh 🎡',
      'titleEn': 'Wheel of fortune for random task assignment 🎡',
    },
    {
      'id': 'history',
      'titleSk': 'Kalendár a história splnených úloh 📅',
      'titleEn': 'Calendar & task history archive 📅',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadLocalVoteState();
    _seedOptionsIfNeeded();
  }

  Future<void> _loadLocalVoteState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        final savedId = prefs.getString('voted_feature_id_${widget.userId}');
        final isActive = _optionsList.any((o) => o['id'] == savedId);
        if (isActive) {
          _votedOptionId = savedId;
        } else {
          _votedOptionId = null;
          prefs.remove('voted_feature_id_${widget.userId}');
        }
        _isLoadingLocal = false;
      });
    } catch (_) {
      setState(() => _isLoadingLocal = false);
    }
  }

  Future<void> _seedOptionsIfNeeded() async {
    try {
      final coll = _firestore.collection('votes');
      
      // Update or create active options
      for (var opt in _optionsList) {
        final docRef = coll.doc(opt['id']);
        final docSnap = await docRef.get();
        if (!docSnap.exists) {
          await docRef.set({
            'id': opt['id'],
            'titleSk': opt['titleSk'],
            'titleEn': opt['titleEn'],
            'votesCount': 0,
          });
        } else {
          await docRef.update({
            'titleSk': opt['titleSk'],
            'titleEn': opt['titleEn'],
          });
        }
      }
      
      // Clean up deprecated options from Firestore
      final activeIds = _optionsList.map((o) => o['id']).toList();
      final allDocs = await coll.get();
      for (var doc in allDocs.docs) {
        if (!activeIds.contains(doc.id)) {
          await doc.reference.delete();
        }
      }
    } catch (e) {
      debugPrint("Error seeding/syncing vote options: $e");
    }
  }

  Future<void> _castVote(String optionId) async {
    setState(() {
      _votedOptionId = optionId;
    });

    try {
      // Save locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('voted_feature_id_${widget.userId}', optionId);

      // Increment in Firestore
      await _firestore.collection('votes').doc(optionId).update({
        'votesCount': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint("Error casting vote: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingLocal) {
      return const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final isSk = Localizations.localeOf(context).languageCode == 'sk';

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('votes').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }
        if (!snapshot.hasData) {
          return const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const SizedBox.shrink();
        }

        // Map and sum up total votes
        int totalVotes = 0;
        final List<Map<String, dynamic>> votesData = [];

        for (var doc in docs) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          final int count = (data['votesCount'] as num? ?? 0).toInt();
          totalVotes += count;
          votesData.add({
            'id': doc.id,
            'titleSk': data['titleSk'] ?? '',
            'titleEn': data['titleEn'] ?? '',
            'votesCount': count,
          });
        }

        // Sort data by order of _optionsList
        votesData.sort((a, b) {
          final indexA = _optionsList.indexWhere((o) => o['id'] == a['id']);
          final indexB = _optionsList.indexWhere((o) => o['id'] == b['id']);
          return indexA.compareTo(indexB);
        });

        final hasVoted = _votedOptionId != null;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          elevation: 4,
          shadowColor: widget.isParent
              ? AppColors.parentPrimary.withOpacity(0.2)
              : AppColors.childPrimary.withOpacity(0.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.isParent
                    ? [Colors.white, Colors.purple.shade50.withOpacity(0.3)]
                    : [Colors.white, Colors.teal.shade50.withOpacity(0.3)],
              ),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.how_to_vote_rounded,
                      color: widget.isParent ? AppColors.parentPrimary : AppColors.childPrimary,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isSk ? "Hlasovanie za vylepšenia 🗳️" : "Vote for Features 🗳️",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: widget.isParent ? AppColors.parentPrimary : AppColors.childPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isSk
                      ? "Daj nám vedieť, ktorú novinku by ste v aplikácii chceli najviac!"
                      : "Let us know which new feature you want the most!",
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 16),
                ...votesData.map((vote) {
                  final String id = vote['id'];
                  final String title = isSk ? vote['titleSk'] : vote['titleEn'];
                  final int count = vote['votesCount'];
                  final double pct = totalVotes > 0 ? (count / totalVotes) : 0.0;
                  final isThisSelected = _votedOptionId == id;

                  if (hasVoted) {
                    // Show Poll results mode
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    if (isThisSelected)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: widget.isParent
                                            ? AppColors.parentPrimary
                                            : AppColors.childPrimary,
                                        size: 16,
                                      ),
                                    if (isThisSelected) const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        title,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isThisSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: isThisSelected ? Colors.black : Colors.grey.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "${(pct * 100).toStringAsFixed(0)}% ($count)",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isThisSelected
                                      ? (widget.isParent ? AppColors.parentPrimary : AppColors.childPrimary)
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 10,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isThisSelected
                                    ? (widget.isParent ? AppColors.parentPrimary : AppColors.childPrimary)
                                    : (widget.isParent
                                        ? AppColors.parentPrimary.withOpacity(0.3)
                                        : AppColors.childPrimary.withOpacity(0.3)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  } else {
                    // Interactive Voting mode
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: InkWell(
                        onTap: () => _castVote(id),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.circle_outlined,
                                color: Colors.grey.shade500,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                }).toList(),
                if (hasVoted) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      isSk
                          ? "Celkovo zahlasovalo: $totalVotes"
                          : "Total votes cast: $totalVotes",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
