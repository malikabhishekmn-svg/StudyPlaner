import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';

class AvatarView extends StatefulWidget {
  final String? avatar;
  final String avatarType;
  final double size;
  final bool showOnlineDot;
  final Color? borderColor;

  const AvatarView({
    super.key,
    this.avatar,
    this.avatarType = 'auto',
    this.size = 42,
    this.showOnlineDot = false,
    this.borderColor,
  });

  @override
  State<AvatarView> createState() => _AvatarViewState();
}

class _AvatarViewState extends State<AvatarView> {
  bool _imgError = false;
  ImageProvider? _cachedProvider;

  @override
  void initState() {
    super.initState();
    _resolveProvider();
  }

  @override
  void didUpdateWidget(covariant AvatarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatar != widget.avatar ||
        oldWidget.avatarType != widget.avatarType) {
      _imgError = false;
      _resolveProvider();
    }
  }

  void _resolveProvider() {
    final showPhoto = isPhotoAvatar(widget.avatar, widget.avatarType);
    final raw = widget.avatar;
    if (!showPhoto || raw == null || raw.isEmpty) {
      _cachedProvider = null;
      return;
    }

    if (raw.startsWith('data:image')) {
      final bytes = _decodeBase64Uri(raw);
      _cachedProvider = bytes != null ? MemoryImage(bytes) : null;
    } else {
      _cachedProvider = CachedNetworkImageProvider(raw);
    }
  }

  Uint8List? _decodeBase64Uri(String uri) {
    try {
      final idx = uri.indexOf('base64,');
      if (idx == -1) return null;
      return base64Decode(uri.substring(idx + 7));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.select<AppProvider, AppColors>((p) => p.colors);
    final showPhoto =
        !_imgError && _cachedProvider != null && isPhotoAvatar(widget.avatar, widget.avatarType);
    final parsed = parseIconAvatar(widget.avatar);
    final innerSize = widget.size - 4;

    final fallbackIcon = Icon(
      resolveMdiIcon(parsed.name),
      size: (widget.size * 0.52).roundToDouble(),
      color: parsed.color,
    );

    final Widget content = showPhoto
        ? ClipOval(
            child: Image(
              image: _cachedProvider!,
              width: innerSize,
              height: innerSize,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) {
                if (!_imgError) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _imgError = true);
                  });
                }
                return fallbackIcon;
              },
            ),
          )
        : fallbackIcon;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.blueBg,
              border: Border.all(
                color: widget.borderColor ?? colors.blueBorder,
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: content,
          ),
          if (widget.showOnlineDot)
            Positioned(
              bottom: -1,
              right: -1,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.bgCard, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
