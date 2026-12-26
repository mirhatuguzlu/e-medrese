import 'package:cached_network_image/cached_network_image.dart';
import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/feed_repository.dart';
import 'package:e_medrese/domain/entities/feed.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/posts/new_post_page.dart';
import 'package:e_medrese/presentation/features/posts/post_file_page.dart';
import 'package:e_medrese/presentation/features/posts/post_page.dart';
import 'package:e_medrese/presentation/widgets/author_label.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Paylaşım akışı; her üye paylaşım yapabilir.
class PostsPage extends ConsumerWidget {
  /// [medrese]'nin paylaşımları.
  const PostsPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paylaşımlar')),
      body: ResultListView<Post>(
        value: ref.watch(postsProvider(medrese.id)),
        onRefresh: () => ref.refresh(postsProvider(medrese.id).future),
        emptyIcon: Icons.forum_outlined,
        emptyText: 'Henüz paylaşım yok. İlk paylaşımı sen yap.',
        separated: false,
        itemBuilder: (context, p) => Card(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push(PostPage(medrese: medrese, post: p)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PostContent(
                  medreseId: medrese.id,
                  post: p,
                  author: authorLabel(
                    ref,
                    medreseId: medrese.id,
                    authorId: p.authorId,
                    name: p.authorName,
                  ),
                ),
                const Divider(height: 1, indent: 20, endIndent: 20),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: _CommentCount(count: p.commentCount),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Paylaş'),
        onPressed: () => context.push(NewPostPage(medrese: medrese)),
      ),
    );
  }
}

/// Paylaşım kartının içeriği; akışta ve paylaşım sayfasında kullanılır.
class PostContent extends ConsumerWidget {
  /// [post] içeriği.
  const PostContent({
    required this.medreseId,
    required this.post,
    required this.author,
    super.key,
  });

  /// Medrese.
  final String medreseId;

  /// Paylaşım.
  final Post post;

  /// Yazanın gösterilecek adı.
  final String author;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MemberPhoto(
                medreseId: medreseId,
                userId: post.authorId,
                name: post.authorName,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(author, style: theme.textTheme.titleMedium),
                    Text(
                      postedAt(post.createdAt, edited: post.edited),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (post.body.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(post.body, style: theme.textTheme.bodyLarge),
          ],
          for (final f in post.files) _FileTile(file: f),
        ],
      ),
    );
  }
}

/// Akıştaki kartın altında yorum sayısı.
class _CommentCount extends StatelessWidget {
  const _CommentCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.mode_comment_outlined,
          size: 20,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            count == 0 ? 'İlk yorumu sen yaz' : '$count yorum',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Paylaşımdaki dosya: fotoğraf büyük, PDF satır olarak; dokununca açılır.
class _FileTile extends ConsumerWidget {
  const _FileTile({required this.file});

  final PostFile file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(feedRepositoryProvider);
    void open() => context.push(PostFilePage(file: file));
    return Card.outlined(
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: switch (file.kind) {
        PostFileKind.image => Semantics(
          button: true,
          label: 'Fotoğraf: ${file.name}',
          child: InkWell(
            onTap: open,
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: CachedNetworkImage(
                imageUrl: repo.fileUrl(file),
                cacheKey: file.path,
                httpHeaders: repo.fileHeaders,
                // Akışta tam boy çözmek belleği doldurur.
                memCacheWidth: 1080,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) =>
                    const Center(child: Icon(Icons.image_outlined, size: 40)),
              ),
            ),
          ),
        ),
        PostFileKind.pdf => ListTile(
          leading: const Icon(Icons.picture_as_pdf_outlined, size: 32),
          title: Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(formatBytes(file.size)),
          trailing: const Icon(Icons.chevron_right),
          onTap: open,
        ),
      },
    );
  }
}
