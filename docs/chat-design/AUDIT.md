# Mobile chat presentation audit

The transcript is composed by ChatPage. The same message renderers serve Ask, contextual chat and the first Space conversation.

| Source | Widgets and widget builders | Design block and retained behavior |
|---|---|---|
| ask_answer_view.dart | `AskQuestionCard`, `AskAnswerView`, `_ChatStockRow`, `_ResultRow` | User message, Assistant message, stock and source List cards. Preserves Markdown, links, units, shortages, match basis, images, truncated results and read evidence. |
| chat_page.dart | `ChatPage`, `_TypingDots`, `_Dot`, `_voiceDimmed`, `_inboxTitleMenu`, `_buildHeader`, `_buildBack`, `_buildEmptyState`, `_capturePreviewSurface`, `_nativeReviewLauncher`, `_capturePreview`, `_buildAssistantMessage`, `_photoPreview`, `_worldLanding`, `_daySeparator`, `_messageEntrance` | Transcript ordering, day separators, queued messages, assistant status, question choices, proposals, save and import receipts, links, empty and failed replies, navigation and composer. Each action retains its original handler. |
| chat_progress.dart | `ChatProgress`, `ShinyStatusText` | Thinking line, current step, animation and expandable activity history. |
| activity_label.dart | `ActivityLabel`, `ScanPlaceholders` | Extraction progress, including scan-specific placeholders. |
| chat_viewport.dart | `ChatViewport`, `_chrome`, `_previewLayout` | Measured floating bars and accessible transcript insets. |
| chat_capture_card.dart | `ChatCaptureCard`, `_saveLabel`, `_errorNotice`, `_photoReview`, `_thumbnailFallback` | Action, Result and Error cards. Text and photo drafts, selection, edit, retry, review, duplicate choices, source image, destination, save, partial success and receipt. |
| chat_item_action_card.dart | `ChatItemActionCard` | Change and Result cards. Diffs, status, destructive confirmation, refresh, cancellation, item links and conflict errors. |
| chat_photo_attachment_card.dart | `ChatPhotoAttachmentCard` | Change card and candidate List. Retains match selection, alternate query, cancellation and saved attachment details. |
| chat_question_sheet.dart | `ChatQuestionSheet`, `ChatQuestionOptions` | Quick replies plus custom text through the existing submit path. |
| chat_history_sheet.dart | `ChatHistorySheet` | History sheet, row dates, search, selected chat, delete, new, retry and empty states. |
| chat_context_picker.dart | `ChatContextPicker` | Picker sheet. Keeps scope, source limits, selection, pagination, search and retry. |
| chat_source_menu.dart | `_SourceMenu` | Add to chat sheet, existing attachment and inventory actions. |
| assistant_connections_page.dart | `AssistantConnectionsPage` | Connections sheet or page, preserves setup, management and destination links. |
| inventory_chat_button.dart | `InventoryChatButton`, `_InventoryChatSheet` | Space and item scoped entry and question sheet. |
| native_chat_menu_button.dart | `NativeChatMenuButton` | Native menu host, preserves native actions and accessibility. |
| voice_composer_panel.dart | `VoiceComposerPanel`, `_ListeningDot` | Composer recording, timer, transcript countdown, send, edit, cancel and error. |
| message_actions.dart | `MessageActions` | Message actions, copy toast, vote, retry and optional feedback sheet. |
| streaming_text_fade.dart | `StreamingTextFade`, `_FadeWidget` | Text streaming animation. |
| native_scan_progress.dart | `NativeScanProgress`, `_scanSurface` | Native scan progress embedded in chat. |
| extraction_details_sheet.dart |  | Extraction steps sheet. |
| extraction_progress_panel.dart | `ScanPhotoFrame`, `ExtractionProgressPanel` | Photo progress and expandable steps. |
| scan_region.dart |  | Source image with selectable regions, retains original geometry. |
| world_composer.dart | `WorldComposer`, `_ComposerSurface`, `_idleComposer` | Composer, capture menu, chips, voice and keyboard controls. |
| world_action_card.dart | `WorldActionCard` | Structure Change card and Result receipt with original approval and open actions. |
| inventory_inbox.dart | `InventoryTitle`, `InventoryOptions`, `_SuggestionRow`, `InventoryInbox`, `_InventorySummary`, `InventoryWelcome` | Only the welcome and its chat options are in scope. Personalised welcome, profile-ordered start options, sample offer, example questions. Home inbox remains separate. |
| first_space.dart | `_Arrival`, `FirstSpaceAskLanding`, `_ComposerAnchor`, `_StartButton`, `FirstSpaceDirectory` | First Space chat landing and composer. Directory and standalone first Space flow retain their own layout. |

## Specialized presentations

Photo overlays, crop editing, camera permission screens, native confirmations, native pickers and live voice meters retain their specialized controls. The chat surfaces around them use the corresponding card, sheet or composer. Shared scanner and Home screens stay outside the chat redesign.

## Build 317

The main conversation, scoped conversations and chat history share the chat palette. The Home inbox keeps its existing theme. User messages have an asymmetric bubble. Assistant text, streaming Markdown and inline choices render directly in the transcript. The choice sends its server-provided reply. Custom answers use the existing text field. The standalone chooser retains its sheet and dismiss behavior.

| Presentation | Implementation |
|---|---|
| Working, finished, stopped, queued | ChatProgress records public steps in the mounted row. The petal breathes while working and the row expands on tap. The stopped stream uses the existing cancellation path. A queued user message is dimmed and labeled. |
| Sources, matches, shortages and tables | AskAnswerView renders stock rows and sources with their existing open actions. ChatTableList shows the first three simple table rows and preserves extra columns and inline resource links. Structured project readiness keeps the required and available amounts. Complex Markdown tables retain horizontal scrolling and horizontal dividers. |
| Draft, edit, move, delete, reorder, structure and photo match | Existing card widgets use ChatCard. Draft rows retain selection, unknown quantities, prices, locations and edit actions. The existing duplicate decision uses an inset bottom sheet. Item and structure actions show pending status and confirmation. |
| Saved, partly saved, failed, interrupted and rate limited | Capture receipts retain saved quantities, review rows, failures, safe retry and resource links. Failed replies show their original message and retry together in an error card. Import receipts retain the destination link and follow-up. |
| First conversation | InventoryWelcome reads the existing profile. Its three eligible start actions appear in their existing priority order. The sample offer retains its existing eligibility check. Accounts with stock receive the existing inventory-specific message. |
| Shared widgets | ChatPalette, ChatCard, ChatPetal, ChatTile, ChatReplyChip, ChatStatusTag, ChatSuccess, ChatTableList and showChatSheet. Chat-only composer styling is opt-in on WorldComposer. |
| Native and specialized views | The existing iOS history presenter, attachment menu, Space picker, camera, crop editor, voice recording panel and destructive alerts keep their platform-specific controls. The chat sheet style applies to Flutter-owned sheets. |

The gallery uses deterministic inventory fixtures. Its SE and Pro Max layouts measure 375 by 667 and 440 by 956 logical points. The extra captures exercise the actual app widgets and callbacks for deletion, duplicate decisions, failed saves, source pickers, attachments and voice. Real account registration, live inference and physical-device VoiceOver are outside the recorded fixture coverage.
