import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/articles_database.dart';

class ArticleDetailScreen extends StatelessWidget {
  final Map<String, dynamic> article;

  const ArticleDetailScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categoryLabel =
        ArticlesDatabase.categoryNames[article['category']] ?? '';
    final content = article['content'] as String;
    final paragraphs = content.split('\n\n');

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        backgroundColor: AppTheme.getBackgroundColor(context),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(
                  text:
                      '${article['title']}\n\n${article['summary']}\n\n-- Колории',
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Emoji header
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                article['emoji'] as String,
                style: const TextStyle(fontSize: 36),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              article['title'] as String,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                  ),
            ),
            const SizedBox(height: 12),

            // Meta row
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Text(
                    categoryLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: AppTheme.getTextMuted(context),
                ),
                const SizedBox(width: 4),
                Text(
                  '${article['readMinutes']} мин чтения',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.getTextMuted(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Summary card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(color: AppTheme.getBorderColor(context)),
              ),
              child: Text(
                article['summary'] as String,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.getTextSecondary(context),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Content paragraphs
            ...paragraphs.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  p,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.65,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
