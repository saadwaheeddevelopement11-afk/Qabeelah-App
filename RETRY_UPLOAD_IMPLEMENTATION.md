# Retry Upload Implementation Guide

## Overview
Added retry upload functionality to RecentUploadsVC that allows users to retry failed uploads without leaving the screen.

## Changes Made

### 1. Created UploadService.swift
- Extracted upload logic from UploadVC into a reusable service
- Handles thumbnail upload, video upload, and API calls
- Supports progress tracking and cancellation
- Optimized with better timeout settings and error handling

### 2. Updated RecentUploadsVC.swift
- Added `retryUpload(_:)` method to handle retry button taps
- Added `getFilePath(for:)` helper to locate original files
- Added `performRetryUpload(for:filePath:)` to start retry process
- Updated cell configuration to show retry button for failed uploads (status = 3)

### 3. Updated RecentUploadsCell.swift
- Added `@IBOutlet weak var retryBtn: UIButton!` outlet

### 4. Updated UploadVC.swift
- Now stores the actual file path in `MediaRecord.filePath` for retry functionality

## Required XIB Update

**IMPORTANT:** You need to add the retry button to `RecentUploadsCell.xib`:

1. Open `RecentUploadsCell.xib` in Xcode
2. Add a UIButton to the cell
3. Connect it to the `retryBtn` outlet in RecentUploadsCell.swift
4. Position it appropriately (e.g., next to the cancel button or below the status)
5. Style it as needed (blue background, white text, rounded corners)

## How It Works

1. When an upload fails (status = 3), a "Retry" button appears in the cell
2. User taps "Retry" → confirmation alert appears
3. On confirmation:
   - Status changes to "Uploading" (status = 1)
   - UploadService starts the upload process
   - User stays in RecentUploadsVC (no navigation)
4. Upload proceeds in background with progress tracking

## Optimizations Made

1. **Better Timeout Settings:**
   - Request timeout: 5 minutes
   - Resource timeout: 1 hour (for large files)
   - Allows cellular access

2. **Progress Tracking:**
   - Real-time progress callbacks
   - Better error handling

3. **File Path Handling:**
   - Handles different path formats (file://, absolute paths)
   - Validates file existence before upload

## Future Improvements

1. Store additional metadata in MediaRecord:
   - Category ID
   - Allow comments flag
   - Privacy setting
   - Community ID
   
   Currently using defaults for retry, but these should be stored for accurate retry.

2. Background Upload Support:
   - Consider using background URLSession for better reliability
   - Handle app termination during upload

3. Progress Indicator:
   - Show upload progress percentage in the cell
   - Update status label with progress

4. Multiple Retry Attempts:
   - Track retry count
   - Implement exponential backoff

## Testing

1. Upload a video and let it fail (or manually set status to 3)
2. Verify retry button appears
3. Tap retry and confirm upload starts
4. Verify user stays in RecentUploadsVC
5. Check that status updates correctly

