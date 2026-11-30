import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/wishlist/wishlist_rules.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'user_wishlist_model.dart';
export 'user_wishlist_model.dart';

class UserWishlistWidget extends StatefulWidget {
  const UserWishlistWidget({
    super.key,
    required this.type,
    required this.itemID,
    double? iconSize,
    this.containersize,
    required this.iconsize,
  }) : iconSize = iconSize ?? 18.0;

  final String? type;
  final String? itemID;
  final double iconSize;
  final int? containersize;
  final int? iconsize;

  @override
  State<UserWishlistWidget> createState() => _UserWishlistWidgetState();
}

class _UserWishlistWidgetState extends State<UserWishlistWidget> {
  late UserWishlistModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => UserWishlistModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  /// What the heart shows from the moment it is tapped until the user record
  /// catches up; null the rest of the time. This is what makes a tap feel
  /// instant.
  bool? _azyPending;

  @override
  void didUpdateWidget(UserWishlistWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemID != widget.itemID || oldWidget.type != widget.type) {
      _azyPending = null;
    }
  }

  /// Adds the item to the wishlist, or takes it out when [inWishlist].
  ///
  /// The heart flips at once; the write follows. If the write fails the heart
  /// goes back to what the user record says.
  Future<void> _azyToggle(bool inWishlist) async {
    if (widget.type == 'product') {
      safeSetState(() => _azyPending = !inWishlist);
      try {
        if (inWishlist) {
          _model.wishlistItems = azyWishlistWithout(
            currentUserDocument?.userWishlistItem,
            id: widget.itemID,
            type: widget.type,
          );

          await currentUserReference!.update({
            ...mapToFirestore(
              {
                'user_wishlist_item': getUserWishlistItemListFirestoreData(
                  _model.wishlistItems,
                ),
              },
            ),
          });
        } else {
          await currentUserReference!.update({
            ...mapToFirestore(
              {
                'user_wishlist_item': FieldValue.arrayUnion([
                  getUserWishlistItemFirestoreData(
                    createUserWishlistItemStruct(
                      wishlistItemId: widget.itemID,
                      entityType: widget.type,
                      addedAt: getCurrentTimestamp,
                      clearUnsetFields: false,
                    ),
                    true,
                  )
                ]),
              },
            ),
          });
        }
      } finally {
        _azyPending = null;
        if (mounted) {
          setState(() {});
        }
      }
    }
    if (!mounted) {
      return;
    }
    _model.refresh = (_model.refresh!) + 1;
    _model.updatePage(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: loggedIn == true,
      child: Container(
        width: widget.containersize?.toDouble(),
        height: widget.containersize?.toDouble(),
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).primaryBackground,
          borderRadius: BorderRadius.circular(100.0),
          shape: BoxShape.rectangle,
          border: Border.all(
            color: FlutterFlowTheme.of(context).buttonBorder,
          ),
        ),
        alignment: const AlignmentDirectional(0.0, 0.0),
        // One place decides filled or outline, and it sits inside the widget
        // that follows the user record, so a heart on a listing fills in
        // when the item was added from another page. Exactly one icon is
        // always drawn.
        child: AuthUserStreamWidget(
          builder: (context) {
            final inWishlist = _azyPending ??
                azyWishlistHas(
                  currentUserDocument?.userWishlistItem,
                  id: widget.itemID,
                  type: widget.type,
                );
            return InkWell(
              splashColor: Colors.transparent,
              focusColor: Colors.transparent,
              hoverColor: Colors.transparent,
              highlightColor: Colors.transparent,
              onTap: () async {
                await _azyToggle(inWishlist);
              },
              child: Container(
                width: widget.containersize?.toDouble(),
                height: widget.containersize?.toDouble(),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(
                    color: Colors.transparent,
                  ),
                ),
                child: Padding(
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(0.0, 2.0, 0.0, 0.0),
                  child: Icon(
                    inWishlist ? FFIcons.kvector3 : FFIcons.kvector2,
                    color: FlutterFlowTheme.of(context).secondaryText,
                    size: widget.iconSize,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
