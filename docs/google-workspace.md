# Google Workspace Integration

## Overview

Lisa connects to Google Workspace services (Gmail, Calendar, Drive, Docs, Sheets, Contacts) through a custom Python CLI script (`google_api.py`) using OAuth2 authentication. This enables programmatic access to email, calendar events, file storage, documents, spreadsheets, and contacts.

## OAuth2 Setup

### Step 1: Google Cloud Console Project

1. Navigate to [Google Cloud Console](https://console.cloud.google.com/).
2. Create a new project (or select an existing one).
3. Enable the required APIs:
   - Gmail API
   - Google Calendar API
   - Google Drive API
   - Google Docs API
   - Google Sheets API
   - Google People API (Contacts)

### Step 2: Configure Consent Screen

1. Go to **APIs & Services → OAuth consent screen**.
2. Select **External** user type (unless using a Google Workspace organization).
3. Fill in the required fields (app name, support email, developer contact).
4. Add the required scopes (see below).
5. If in testing mode, add your Google account as a test user.
6. Publish the consent screen when ready (or keep in testing for personal use).

### Step 3: Create Desktop App Credentials

1. Go to **APIs & Services → Credentials**.
2. Click **Create Credentials → OAuth client ID**.
3. Application type: **Desktop app**.
4. Give it a descriptive name (e.g., `Lisa Agent`).
5. Click **Create**.

### Step 4: Download and Place Credentials

1. Download the `client_secret.json` file from the credentials page.
2. Place it at the expected path:

```
~/.hermes/google_client_secret.json
```

This file contains the client ID and client secret used for OAuth2 flows.

## Token Management

On first use, the OAuth2 flow opens a browser for authorization. After the user grants access, a refresh token is saved to:

```
google_token.json
```

The token is **automatically refreshed** when it expires. No manual intervention is required after the initial authorization.

## OAuth2 Scopes

The following scopes are requested:

| Scope | Service | Purpose |
|-------|---------|---------|
| `https://www.googleapis.com/auth/gmail.readonly` | Gmail | Read emails |
| `https://www.googleapis.com/auth/gmail.send` | Gmail | Send emails |
| `https://www.googleapis.com/auth/gmail.modify` | Gmail | Modify emails (labels, read/unread) |
| `https://www.googleapis.com/auth/calendar` | Calendar | Full calendar access |
| `https://www.googleapis.com/auth/drive` | Drive | Full Drive access |
| `https://www.googleapis.com/auth/documents` | Docs | Read/write documents |
| `https://www.googleapis.com/auth/spreadsheets` | Sheets | Read/write spreadsheets |
| `https://www.googleapis.com/auth/contacts` | Contacts | Read/write contacts |

## CLI Interface

The integration is accessed via the `google_api.py` script:

```
python google_api.py <service> <action> [args]
```

### Gmail

```bash
# Search emails
python google_api.py gmail search "query"

# Get a specific email by ID
python google_api.py gmail get <message_id>

# Send a new email
python google_api.py gmail send --to "recipient@example.com" --subject "Subject" --body "Message body"

# Reply to an email
python google_api.py gmail reply <message_id> --body "Reply body"
```

### Calendar

```bash
# List upcoming events
python google_api.py calendar list [--days 7]

# Create a new event
python google_api.py calendar create --summary "Meeting" --start "2025-01-15T10:00:00" --end "2025-01-15T11:00:00"
```

### Drive

```bash
# Search files
python google_api.py drive search "query"

# Get file metadata
python google_api.py drive get <file_id>

# Download a file
python google_api.py drive download <file_id> [--output /path/to/save]
```

### Docs

```bash
# Get document content
python google_api.py docs get <document_id>
```

### Sheets

```bash
# Get spreadsheet data
python google_api.py sheets get <spreadsheet_id> [--range "Sheet1!A1:D10"]

# Update cells
python google_api.py sheets update <spreadsheet_id> --range "Sheet1!A1" --values ' [["value"]]'

# Append rows
python google_api.py sheets append <spreadsheet_id> --range "Sheet1!A1" --values ' [["col1","col2"]]'
```

### Contacts

```bash
# List contacts
python google_api.py contacts list

# Search contacts
python google_api.py contacts search "name or email"
```

## Region Restrictions

Google Workspace API availability may vary by region. Some Google services or features may be restricted or unavailable in certain countries due to local regulations or sanctions. If API calls fail with 403 errors unrelated to authentication, verify that:

- The Google Cloud project is not subject to regional restrictions.
- The target Google Workspace account is in a supported region.
- The specific API endpoint is available in the user's region.

Workarounds include routing through a VPN or using a Google Workspace organization registered in an unrestricted region.

## Troubleshooting

- **Token expired**: Delete `google_token.json` and re-authorize.
- **Consent screen not published**: Add the user as a test user in the consent screen configuration.
- **API not enabled**: Verify all required APIs are enabled in Google Cloud Console.
- **Rate limits**: Google APIs enforce rate limits. The script handles 429 errors with exponential backoff.
