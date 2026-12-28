import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/ai_agent_provider.dart';
import '../../data/models/ai_agent_model.dart';

class AiAssistantSheet extends StatefulWidget {
  const AiAssistantSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AiAssistantSheet(),
    );
  }

  @override
  State<AiAssistantSheet> createState() => _AiAssistantSheetState();
}

class _AiAssistantSheetState extends State<AiAssistantSheet> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final familyId = authProvider.currentUser?.familyId ?? authProvider.familyCode ?? 'family_mock_id';
      final aiProvider = Provider.of<AiAgentProvider>(context, listen: false);
      aiProvider.initChatStream(familyId);
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _handleSend(String promptText) {
    if (promptText.trim().isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final aiProvider = Provider.of<AiAgentProvider>(context, listen: false);

    final familyId = authProvider.currentUser?.familyId ?? authProvider.familyCode ?? 'family_mock_id';
    final userId = authProvider.currentUser?.uid ?? 'user_id';
    final userName = authProvider.currentUser?.displayName ?? 'Rodič';

    _textController.clear();
    aiProvider.sendMessage(
      familyId: familyId,
      userId: userId,
      userName: userName,
      text: promptText,
    );

    Future.delayed(const Duration(milliseconds: 200), _scrollToBottom);
  }

  @override
  Widget build(BuildContext context) {
    final aiProvider = Provider.of<AiAgentProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final user = authProvider.currentUser;
    final accentColor = AppColors.getThemeColorByIndex(
      user?.themeIndex,
      displayName: user?.displayName,
      avatarUrl: user?.avatarUrl,
    );
    final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.textDark;
    final subTextColor = isDark ? Colors.white60 : Colors.grey.shade600;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.82,
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: isDark ? Border(top: BorderSide(color: borderColor)) : null,
        ),
        child: Column(
          children: [
            // Header handle
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 12),

            // Title bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.smart_toy_rounded,
                      color: accentColor,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "AI Asistent 🤖",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        Text(
                          "Prepojené s Firebase Cloud Firestore DB",
                          style: TextStyle(
                            fontSize: 12,
                            color: subTextColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: subTextColor),
                  ),
                ],
              ),
            ),
            Divider(height: 24, color: borderColor),

            // Quick preset prompt chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _buildQuickChip("🧹 Vytvor úlohu vyniesť smeti (20b)", isDark, accentColor),
                  _buildQuickChip("🍽️ Vytvor úlohu umyť riad (30b)", isDark, accentColor),
                  _buildQuickChip("🎁 Navrhni odmenu pre deti", isDark, accentColor),
                  _buildQuickChip("📊 Zhodnoť týždenný pokrok", isDark, accentColor),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Chat Messages area
            Expanded(
              child: aiProvider.messages.isEmpty
                  ? Center(
                      child: CircularProgressIndicator(color: accentColor),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: aiProvider.messages.length,
                      itemBuilder: (context, index) {
                        final msg = aiProvider.messages[index];
                        return _buildMessageBubble(msg, isDark, accentColor);
                      },
                    ),
            ),

            if (aiProvider.isLoading)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: accentColor),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "AI Asistent premýšľa...",
                      style: TextStyle(fontSize: 13, color: subTextColor, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),

            // Input field bar
            SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.fromLTRB(12, 12, 12, MediaQuery.of(context).padding.bottom + 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
                  border: Border(top: BorderSide(color: borderColor)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        style: TextStyle(color: textColor, fontSize: 14),
                        textInputAction: TextInputAction.send,
                        onSubmitted: _handleSend,
                        decoration: InputDecoration(
                          hintText: "Napíšte AI asistentovi požiadavku...",
                          hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade500, fontSize: 14),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: accentColor, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _handleSend(_textController.text),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickChip(String label, bool isDark, Color accentColor) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        backgroundColor: isDark ? accentColor.withOpacity(0.18) : accentColor.withOpacity(0.1),
        labelStyle: TextStyle(color: isDark ? Colors.white : accentColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: BorderSide(color: accentColor.withOpacity(isDark ? 0.35 : 0.25)),
        onPressed: () => _handleSend(label),
      ),
    );
  }

  Widget _buildMessageBubble(AiChatMessageModel msg, bool isDark, Color accentColor) {
    final isUser = msg.sender == 'user';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy_rounded, color: accentColor, size: 18),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser
                    ? accentColor
                    : (isDark ? const Color(0xFF0F172A) : Colors.grey.shade100),
                border: !isUser && isDark ? Border.all(color: Colors.white.withOpacity(0.12)) : null,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    msg.senderName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isUser
                          ? Colors.white.withOpacity(0.85)
                          : (isDark ? Colors.white60 : Colors.grey.shade700),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: isUser ? Colors.white : (isDark ? Colors.white : AppColors.textDark),
                    ),
                  ),
                  if (msg.actionType == 'create_task') ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isUser
                            ? Colors.white.withOpacity(0.2)
                            : (isDark ? Colors.green.withOpacity(0.18) : Colors.green.shade50),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isUser
                              ? Colors.white.withOpacity(0.3)
                              : (isDark ? Colors.green.withOpacity(0.4) : Colors.green.shade200),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: isUser ? Colors.white : (isDark ? Colors.greenAccent : Colors.green.shade700),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "Úloha automaticky pridaná do databázy!",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isUser ? Colors.white : (isDark ? Colors.greenAccent : Colors.green.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 14,
              backgroundColor: accentColor.withOpacity(0.18),
              child: Icon(Icons.person_rounded, size: 18, color: accentColor),
            ),
          ],
        ],
      ),
    );
  }
}
