import 'package:flutter/cupertino.dart';
import 'package:jhentai/src/pages/download/mixin/basic/multi_select/multi_select_download_page_mixin.dart';

import '../../../../mixin/scroll_to_top_logic_mixin.dart';
import '../../../../mixin/scroll_to_top_page_mixin.dart';
import '../../../../mixin/scroll_to_top_state_mixin.dart';
import '../basic/multi_select/multi_select_download_page_logic_mixin.dart';
import '../basic/multi_select/multi_select_download_page_state_mixin.dart';
import 'archive_download_page_logic_mixin.dart';
import 'archive_download_page_state_mixin.dart';

mixin ArchiveDownloadPageMixin on StatelessWidget implements Scroll2TopPageMixin, MultiSelectDownloadPageMixin {
  ArchiveDownloadPageLogicMixin get archiveDownloadPageLogic;

  ArchiveDownloadPageStateMixin get archiveDownloadPageState;

  @override
  Scroll2TopLogicMixin get scroll2TopLogic => archiveDownloadPageLogic;

  @override
  Scroll2TopStateMixin get scroll2TopState => archiveDownloadPageState;

  @override
  MultiSelectDownloadPageLogicMixin get multiSelectDownloadPageLogic => archiveDownloadPageLogic;

  @override
  MultiSelectDownloadPageStateMixin get multiSelectDownloadPageState => archiveDownloadPageState;

  @override
  List<Widget> buildBottomAppBarButtons() {
    return [
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.checkmark_alt_circle,
        isAccent: true,
        onPressed: archiveDownloadPageLogic.selectAllItem,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.play_fill,
        onPressed: archiveDownloadPageLogic.handleMultiResumeTasks,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.pause_fill,
        onPressed: archiveDownloadPageLogic.handleMultiPauseTasks,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.folder,
        onPressed: archiveDownloadPageLogic.handleMultiChangeGroup,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.trash,
        isDestructive: true,
        onPressed: archiveDownloadPageLogic.handleMultiDelete,
      ),
      MultiSelectGlassActionButton(
        icon: CupertinoIcons.sparkles,
        onPressed: archiveDownloadPageLogic.handleChangeParseSource,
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
