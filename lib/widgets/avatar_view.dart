import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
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

  @override
  void didUpdateWidget(covariant AvatarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatar != widget.avatar) {
      _imgError = false;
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
    final colors = context.watch<AppProvider>().colors;
    final showPhoto = !_imgError && isPhotoAvatar(widget.avatar, widget.avatarType);
    final parsed = parseIconAvatar(widget.avatar);
    final innerSize = widget.size - 4;

    Widget content;
    if (showPhoto && widget.avatar != null) {
      if (widget.avatar!.startsWith('data:image')) {
        final bytes = _decodeBase64Uri(widget.avatar!);
        if (bytes != null) {
          content = ClipOval(
            child: Image.memory(
              bytes,
              width: innerSize,
              height: innerSize,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return Icon(
                  resolveMdiIcon(parsed.name),
                  size: (widget.size * 0.52).roundToDouble(),
                  color: parsed.color,
                );
              },
            ),
          );
        } else {
          content = Icon(
            resolveMdiIcon(parsed.name),
            size: (widget.size * 0.52).roundToDouble(),
            color: parsed.color,
          );
        }
      } else {
        content = ClipOval(
          child: Image.network(
            widget.avatar!,
            width: innerSize,
            height: innerSize,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Icon(
              resolveMdiIcon(parsed.name),
              size: (widget.size * 0.52).roundToDouble(),
              color: parsed.color,
            ),
          ),
        );
      }
    } else {
      content = Icon(
        resolveMdiIcon(parsed.name),
        size: (widget.size * 0.52).roundToDouble(),
        color: parsed.color,
      );
    }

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
