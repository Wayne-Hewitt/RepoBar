<script lang="ts">
  import type { Repository, Issue, IssueDetail } from '$lib/types';
  import { getIssueDetail, addIssueComment, closeIssue, reopenIssue, openUrl } from '$lib/api';
  import { navigationStore } from '$lib/stores/navigation';

  interface Props {
    repo: Repository;
    issue: Issue;
  }

  let { repo, issue }: Props = $props();

  let detail: IssueDetail | null = $state(null);
  let loading = $state(true);
  let error: string | null = $state(null);
  let actionLoading = $state(false);
  let actionError: string | null = $state(null);

  // Comment form state
  let showCommentForm = $state(false);
  let newComment = $state('');
  let submittingComment = $state(false);

  // Load issue detail
  $effect(() => {
    const currentIssue = issue;
    let cancelled = false;

    async function load() {
      loading = true;
      error = null;
      const [owner, name] = repo.full_name.split('/');

      try {
        const data = await getIssueDetail(owner, name, currentIssue.number);
        if (!cancelled) detail = data;
      } catch (err) {
        console.error('Failed to load issue detail:', err);
        if (!cancelled) error = 'Failed to load issue details';
      } finally {
        if (!cancelled) loading = false;
      }
    }

    load();

    return () => {
      cancelled = true;
    };
  });

  function goBack() {
    navigationStore.goBack();
  }

  async function handleOpenOnGitHub() {
    try {
      await openUrl(issue.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleCloseIssue() {
    if (!detail || actionLoading) return;
    actionLoading = true;
    actionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await closeIssue(owner, name, issue.number);
      if (result.success) {
        // Update local state
        detail = { ...detail, state: 'closed' };
      } else {
        actionError = result.message;
      }
    } catch (err) {
      console.error('Failed to close issue:', err);
      actionError = 'Failed to close issue';
    } finally {
      actionLoading = false;
    }
  }

  async function handleReopenIssue() {
    if (!detail || actionLoading) return;
    actionLoading = true;
    actionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await reopenIssue(owner, name, issue.number);
      if (result.success) {
        // Update local state
        detail = { ...detail, state: 'open' };
      } else {
        actionError = result.message;
      }
    } catch (err) {
      console.error('Failed to reopen issue:', err);
      actionError = 'Failed to reopen issue';
    } finally {
      actionLoading = false;
    }
  }

  async function handleSubmitComment() {
    if (!newComment.trim() || submittingComment) return;
    submittingComment = true;
    actionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await addIssueComment(owner, name, issue.number, newComment.trim());
      if (result.success) {
        // Clear form and reload
        newComment = '';
        showCommentForm = false;
        // Reload issue detail to get new comment
        const data = await getIssueDetail(owner, name, issue.number);
        detail = data;
      } else {
        actionError = result.message;
      }
    } catch (err) {
      console.error('Failed to add comment:', err);
      actionError = 'Failed to add comment';
    } finally {
      submittingComment = false;
    }
  }

  function formatRelativeTime(dateString: string | undefined): string {
    if (!dateString) return '';

    const date = new Date(dateString);
    const now = new Date();
    const diffMs = now.getTime() - date.getTime();
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMins / 60);
    const diffDays = Math.floor(diffHours / 24);

    if (diffDays > 30) {
      const diffMonths = Math.floor(diffDays / 30);
      return `${diffMonths} mo. ago`;
    } else if (diffDays > 0) {
      return `${diffDays} day${diffDays > 1 ? 's' : ''} ago`;
    } else if (diffHours > 0) {
      return `${diffHours} hr. ago`;
    } else if (diffMins > 0) {
      return `${diffMins} min. ago`;
    } else {
      return 'just now';
    }
  }

  function formatDate(dateString: string | undefined): string {
    if (!dateString) return '';
    const date = new Date(dateString);
    return date.toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'short',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit'
    });
  }
</script>

<div class="panel">
  <header class="panel-header">
    <button class="back-btn" onclick={goBack} title="Back" aria-label="Go back to issues list">
      <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
        <path fill-rule="evenodd" d="M7.78 12.53a.75.75 0 0 1-1.06 0L2.47 8.28a.75.75 0 0 1 0-1.06l4.25-4.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042L4.81 7h7.44a.75.75 0 0 1 0 1.5H4.81l2.97 2.97a.75.75 0 0 1 0 1.06Z"/>
      </svg>
    </button>
    <div class="header-icon-wrapper">
      <svg class="header-icon" viewBox="0 0 16 16" fill="currentColor">
        <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
      </svg>
    </div>
    <span class="panel-title">Issue #{issue.number}</span>
    <button class="github-btn" onclick={handleOpenOnGitHub} title="Open on GitHub" aria-label="Open issue on GitHub">
      <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
        <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
      </svg>
    </button>
  </header>

  <div class="panel-content">
    {#if loading}
      <div class="loading-state">
        <span class="spinner"></span>
        <span>Loading...</span>
      </div>
    {:else if error}
      <div class="error-state">{error}</div>
    {:else if detail}
      <!-- Issue header -->
      <div class="issue-header">
        <div class="issue-state" class:open={detail.state === 'open'} class:closed={detail.state === 'closed'}>
          {#if detail.state === 'open'}
            <svg viewBox="0 0 16 16" fill="currentColor">
              <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
            </svg>
            Open
          {:else}
            <svg viewBox="0 0 16 16" fill="currentColor">
              <path d="M11.28 6.78a.75.75 0 0 0-1.06-1.06L7.25 8.69 5.78 7.22a.75.75 0 0 0-1.06 1.06l2 2a.75.75 0 0 0 1.06 0l3.5-3.5Z"/>
              <path d="M16 8A8 8 0 1 1 0 8a8 8 0 0 1 16 0Zm-1.5 0a6.5 6.5 0 1 0-13 0 6.5 6.5 0 0 0 13 0Z"/>
            </svg>
            Closed
          {/if}
        </div>
        <h2 class="issue-title">{detail.title}</h2>
        <div class="issue-meta">
          {#if detail.user}
            <span class="author">
              {#if detail.user.avatar_url}
                <img src={detail.user.avatar_url} alt={detail.user.login} class="author-avatar" />
              {/if}
              {detail.user.login}
            </span>
          {/if}
          <span class="created-at">opened {formatRelativeTime(detail.created_at)}</span>
          <span class="comment-count">{detail.comments_count} comment{detail.comments_count !== 1 ? 's' : ''}</span>
        </div>
      </div>

      <!-- Labels -->
      {#if detail.labels && detail.labels.length > 0}
        <div class="labels-section">
          {#each detail.labels as label}
            <span class="label" style="--label-color: #{label.color || '666'}">
              <span class="label-dot"></span>
              {label.name}
            </span>
          {/each}
        </div>
      {/if}

      <!-- Assignees -->
      {#if detail.assignees && detail.assignees.length > 0}
        <div class="assignees-section">
          <span class="section-label">Assignees:</span>
          <div class="assignee-list">
            {#each detail.assignees as assignee}
              <span class="assignee">
                {#if assignee.avatar_url}
                  <img src={assignee.avatar_url} alt={assignee.login} class="assignee-avatar" />
                {/if}
                {assignee.login}
              </span>
            {/each}
          </div>
        </div>
      {/if}

      <!-- Issue body -->
      {#if detail.body}
        <div class="issue-body">
          <div class="body-content">{detail.body}</div>
        </div>
      {/if}

      <!-- Actions -->
      <div class="actions-bar">
        {#if detail.state === 'open'}
          <button class="action-btn close-btn" onclick={handleCloseIssue} disabled={actionLoading}>
            {#if actionLoading}
              <span class="spinner small"></span>
            {:else}
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M11.28 6.78a.75.75 0 0 0-1.06-1.06L7.25 8.69 5.78 7.22a.75.75 0 0 0-1.06 1.06l2 2a.75.75 0 0 0 1.06 0l3.5-3.5Z"/>
                <path d="M16 8A8 8 0 1 1 0 8a8 8 0 0 1 16 0Zm-1.5 0a6.5 6.5 0 1 0-13 0 6.5 6.5 0 0 0 13 0Z"/>
              </svg>
            {/if}
            Close issue
          </button>
        {:else}
          <button class="action-btn reopen-btn" onclick={handleReopenIssue} disabled={actionLoading}>
            {#if actionLoading}
              <span class="spinner small"></span>
            {:else}
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
              </svg>
            {/if}
            Reopen issue
          </button>
        {/if}
        <button class="action-btn comment-btn" onclick={() => showCommentForm = !showCommentForm}>
          <svg viewBox="0 0 16 16" fill="currentColor">
            <path d="M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h2a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h4.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
          </svg>
          Add comment
        </button>
      </div>

      {#if actionError}
        <div class="action-error">{actionError}</div>
      {/if}

      <!-- Comment form -->
      {#if showCommentForm}
        <div class="comment-form">
          <textarea
            bind:value={newComment}
            placeholder="Leave a comment..."
            rows="3"
            disabled={submittingComment}
            aria-label="New comment text"
          ></textarea>
          <div class="comment-form-actions">
            <button class="cancel-btn" onclick={() => { showCommentForm = false; newComment = ''; }} disabled={submittingComment}>
              Cancel
            </button>
            <button class="submit-btn" onclick={handleSubmitComment} disabled={!newComment.trim() || submittingComment}>
              {#if submittingComment}
                <span class="spinner small"></span>
              {/if}
              Comment
            </button>
          </div>
        </div>
      {/if}

      <!-- Comments -->
      {#if detail.comments && detail.comments.length > 0}
        <div class="comments-section">
          <h3 class="comments-header">Comments ({detail.comments.length})</h3>
          <div class="comments-list">
            {#each detail.comments as comment}
              <div class="comment">
                <div class="comment-header">
                  {#if comment.user}
                    <span class="comment-author">
                      {#if comment.user.avatar_url}
                        <img src={comment.user.avatar_url} alt={comment.user.login} class="comment-avatar" />
                      {/if}
                      {comment.user.login}
                    </span>
                  {/if}
                  <span class="comment-time" title={formatDate(comment.created_at)}>
                    {formatRelativeTime(comment.created_at)}
                  </span>
                </div>
                <div class="comment-body">{comment.body}</div>
              </div>
            {/each}
          </div>
        </div>
      {/if}
    {/if}
  </div>
</div>

<style>
  .panel {
    height: 100%;
    display: flex;
    flex-direction: column;
    background: var(--bg-primary);
  }

  .panel-header {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 12px 14px;
    border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  }

  .back-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    padding: 0;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .back-btn:hover {
    background: rgba(255, 255, 255, 0.1);
    color: var(--text-primary);
  }

  .back-btn svg {
    width: 16px;
    height: 16px;
  }

  .header-icon-wrapper {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    border-radius: 6px;
    background: rgba(88, 166, 255, 0.15);
  }

  .header-icon {
    width: 14px;
    height: 14px;
    color: var(--accent);
  }

  .panel-title {
    flex: 1;
    font-weight: 600;
    font-size: 14px;
    color: var(--text-primary);
  }

  .github-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    padding: 0;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .github-btn:hover {
    background: rgba(255, 255, 255, 0.1);
    color: var(--text-primary);
  }

  .github-btn svg {
    width: 14px;
    height: 14px;
  }

  .panel-content {
    flex: 1;
    overflow-y: auto;
    padding: 12px;
  }

  .loading-state,
  .error-state {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 40px 20px;
    color: var(--text-secondary);
    font-size: 13px;
  }

  .error-state {
    color: var(--status-error);
  }

  /* Issue header */
  .issue-header {
    margin-bottom: 12px;
  }

  .issue-state {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 4px 10px;
    border-radius: 20px;
    font-size: 12px;
    font-weight: 500;
    margin-bottom: 10px;
  }

  .issue-state svg {
    width: 14px;
    height: 14px;
  }

  .issue-state.open {
    background: rgba(46, 160, 67, 0.2);
    color: var(--status-success);
  }

  .issue-state.closed {
    background: rgba(136, 87, 229, 0.2);
    color: #a371f7;
  }

  .issue-title {
    font-size: 16px;
    font-weight: 600;
    line-height: 1.4;
    margin: 0 0 8px 0;
    color: var(--text-primary);
  }

  .issue-meta {
    display: flex;
    align-items: center;
    flex-wrap: wrap;
    gap: 8px;
    font-size: 12px;
    color: var(--text-secondary);
  }

  .author {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-weight: 500;
    color: var(--text-primary);
  }

  .author-avatar {
    width: 16px;
    height: 16px;
    border-radius: 50%;
  }

  /* Labels */
  .labels-section {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
    margin-bottom: 12px;
  }

  .label {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    padding: 3px 8px;
    border-radius: 12px;
    background: rgba(255, 255, 255, 0.08);
    border: 1px solid rgba(255, 255, 255, 0.1);
    color: var(--text-primary);
  }

  .label-dot {
    width: 8px;
    height: 8px;
    border-radius: 50%;
    background-color: var(--label-color);
  }

  /* Assignees */
  .assignees-section {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-bottom: 12px;
    font-size: 12px;
  }

  .section-label {
    color: var(--text-secondary);
  }

  .assignee-list {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
  }

  .assignee {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    padding: 2px 8px;
    background: rgba(255, 255, 255, 0.06);
    border-radius: 12px;
    color: var(--text-primary);
    font-size: 11px;
  }

  .assignee-avatar {
    width: 14px;
    height: 14px;
    border-radius: 50%;
  }

  /* Issue body */
  .issue-body {
    padding: 12px;
    margin-bottom: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
    border: 1px solid rgba(255, 255, 255, 0.06);
  }

  .body-content {
    font-size: 13px;
    line-height: 1.6;
    color: var(--text-primary);
    white-space: pre-wrap;
    word-break: break-word;
  }

  /* Actions */
  .actions-bar {
    display: flex;
    gap: 8px;
    margin-bottom: 12px;
  }

  .action-btn {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 6px 12px;
    border: none;
    border-radius: 6px;
    font-size: 12px;
    font-weight: 500;
    cursor: pointer;
    transition: background-color 0.15s ease;
  }

  .action-btn:disabled {
    opacity: 0.6;
    cursor: not-allowed;
  }

  .action-btn svg {
    width: 14px;
    height: 14px;
  }

  .close-btn {
    background: rgba(136, 87, 229, 0.15);
    color: #a371f7;
  }

  .close-btn:hover:not(:disabled) {
    background: rgba(136, 87, 229, 0.25);
  }

  .reopen-btn {
    background: rgba(46, 160, 67, 0.15);
    color: var(--status-success);
  }

  .reopen-btn:hover:not(:disabled) {
    background: rgba(46, 160, 67, 0.25);
  }

  .comment-btn {
    background: rgba(88, 166, 255, 0.15);
    color: var(--accent);
  }

  .comment-btn:hover:not(:disabled) {
    background: rgba(88, 166, 255, 0.25);
  }

  .action-error {
    padding: 8px 12px;
    margin-bottom: 12px;
    background: rgba(248, 81, 73, 0.15);
    border: 1px solid rgba(248, 81, 73, 0.3);
    border-radius: 6px;
    color: var(--status-error);
    font-size: 12px;
  }

  /* Comment form */
  .comment-form {
    margin-bottom: 16px;
    padding: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
    border: 1px solid rgba(255, 255, 255, 0.1);
  }

  .comment-form textarea {
    width: 100%;
    padding: 10px;
    background: rgba(0, 0, 0, 0.2);
    border: 1px solid rgba(255, 255, 255, 0.1);
    border-radius: 6px;
    color: var(--text-primary);
    font-size: 13px;
    font-family: inherit;
    resize: vertical;
    min-height: 80px;
  }

  .comment-form textarea:focus {
    outline: none;
    border-color: var(--accent);
  }

  .comment-form textarea::placeholder {
    color: var(--text-secondary);
  }

  .comment-form-actions {
    display: flex;
    justify-content: flex-end;
    gap: 8px;
    margin-top: 10px;
  }

  .cancel-btn {
    padding: 6px 12px;
    background: transparent;
    border: 1px solid rgba(255, 255, 255, 0.2);
    border-radius: 6px;
    color: var(--text-secondary);
    font-size: 12px;
    cursor: pointer;
    transition: background-color 0.15s ease, border-color 0.15s ease;
  }

  .cancel-btn:hover:not(:disabled) {
    background: rgba(255, 255, 255, 0.06);
    border-color: rgba(255, 255, 255, 0.3);
  }

  .submit-btn {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 6px 14px;
    background: var(--accent);
    border: none;
    border-radius: 6px;
    color: white;
    font-size: 12px;
    font-weight: 500;
    cursor: pointer;
    transition: background-color 0.15s ease;
  }

  .submit-btn:hover:not(:disabled) {
    background: #4a9eff;
  }

  .submit-btn:disabled {
    opacity: 0.6;
    cursor: not-allowed;
  }

  /* Comments section */
  .comments-section {
    margin-top: 16px;
  }

  .comments-header {
    font-size: 13px;
    font-weight: 600;
    color: var(--text-primary);
    margin: 0 0 12px 0;
    padding-bottom: 8px;
    border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  }

  .comments-list {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .comment {
    padding: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
    border: 1px solid rgba(255, 255, 255, 0.06);
  }

  .comment-header {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-bottom: 8px;
  }

  .comment-author {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    font-size: 12px;
    font-weight: 500;
    color: var(--text-primary);
  }

  .comment-avatar {
    width: 18px;
    height: 18px;
    border-radius: 50%;
  }

  .comment-time {
    font-size: 11px;
    color: var(--text-secondary);
  }

  .comment-body {
    font-size: 13px;
    line-height: 1.5;
    color: var(--text-primary);
    white-space: pre-wrap;
    word-break: break-word;
  }

  /* Spinner */
  .spinner {
    width: 16px;
    height: 16px;
    border: 2px solid rgba(255, 255, 255, 0.2);
    border-top-color: var(--accent);
    border-radius: 50%;
    animation: spin 0.8s linear infinite;
  }

  .spinner.small {
    width: 12px;
    height: 12px;
    border-width: 1.5px;
  }

  @keyframes spin {
    to {
      transform: rotate(360deg);
    }
  }

  @media (prefers-reduced-motion: reduce) {
    .back-btn,
    .github-btn,
    .action-btn,
    .cancel-btn,
    .submit-btn {
      transition: none;
    }

    .spinner {
      animation: none;
    }
  }
</style>
