import 'package:flutter/cupertino.dart';
import 'package:jhentai/src/pages/download/mixin/basic/multi_select/multi_select_download_page_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/gallery/gallery_download_page_state_mixin.dart';

import '../../../../mixin/scroll_to_top_logic_mixin.dart';
import '../../../../mixin/scroll_to_top_page_mixin.dart';
import '../../../../mixin/scroll_to_top_state_mixin.dart';
import 'gallery_download_page_logic_mixin.dart';

mixin GalleryDownloadPageMixin on StatelessWidget implements Scroll2TopPageMixin, MultiSelectDownloadPageMixin {
  GalleryDownloadPageLogicMixin get galleryDownloadPageLogic;

  GalleryDownloadPageStateMixin get galleryDownloadPageState;

  @override
  Scroll2TopLogicMixin get scroll2TopLogic => galleryDownloadPageLogic;

  @override
  Scroll2TopStateMixin get scroll2TopState => galleryDownloadPageState;

  @override
  List<Widget> buildBottomAppBarButtons() {
    return [
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.checkmark_alt_circle,
        isAccent: true,
        onPressed: galleryDownloadPageLogic.selectAllItem,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.play_fill,
        onPressed: galleryDownloadPageLogic.handleMultiResumeTasks,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.pause_fill,
        onPressed: galleryDownloadPageLogic.handleMultiPauseTasks,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.arrow_clockwise,
        onPressed: galleryDownloadPageLogic.handleMultiReDownloadItems,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.folder,
        onPressed: galleryDownloadPageLogic.handleMultiChangeGroup,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.trash,
        isDestructive: true,
        onPressed: galleryDownloadPageLogic.handleMultiDelete,
      ),
      const Expanded(child: SizedBox()),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.xmark,
        isClose: true,
        onPressed: multiSelectDownloadPageLogic.exitSelectMode,
      ),
    ];
  }
}
