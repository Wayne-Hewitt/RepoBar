<script lang="ts">
  import type { Repository, PullRequest, PRDetail } from '$lib/types';
  import { getPRDetail, addPRComment, mergePR, closePR, reopenPR, approvePR, openUrl } from '$lib/api';
  import { navigationStore } from '$lib/stores/navigation';

  interface Props {
    repo: Repository;
    pr: PullRequest;
  }

  let { repo, pr }: Props = $props();

  let detail: PRDetail | null = $state(null);
  let loading = $state(true);
  let error: string | null = $state(null);
  let actionLoading = $state(false);
  let actionError: string | null = $state(null);

  // Comment form state
  let showCommentForm = $state(false);
  let newComment = $state('');
  let submittingComment = $state(false);

  // Merge dialog state
  let showMergeDialog = $state(false);
  let mergeMethod: 'merge' | 'squash' | 'rebase' = $state('merge');

  // Load PR detail
  $effect(() => {
    const currentPR = pr;
    let cancelled = false;

    async function load() {
      loading = true;
      error = null;
      const [owner, name] = repo.full_name.split('/');

      try {
        const data = await getPRDetail(owner, name, currentPR.number);
        if (!cancelled) detail = data;
      } catch (err) {
        console.error('Failed to load PR detail:', err);
        if (!cancelled) error = 'Failed to load PR details';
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
      await openUrl(pr.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleClosePR() {
    if (!detail || actionLoading) return;
    actionLoading = true;
    actionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await closePR(owner, name, pr.number);
      if (result.success) {
        detail = { ...detail, state: 'closed' };
      } else {
        actionError = result.message;
      }
    } catch (err) {
      console.error('Failed to close PR:', err);
      actionError = 'Failed to close PR';
    } finally {
      actionLoading = false;
    }
  }

  async function handleReopenPR() {
    if (!detail || actionLoading) return;
    actionLoading = true;
    actionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await reopenPR(owner, name, pr.number);
      if (result.success) {
        detail = { ...detail, state: 'open' };
      } else {
        actionError = result.message;
      }
    } catch (err) {
      console.error('Failed to reopen PR:', err);
      actionError = 'Failed to reopen PR';
    } finally {
      actionLoading = false;
    }
  }

  async function handleMergePR() {
    if (!detail || actionLoading) return;
    actionLoading = true;
    actionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await mergePR(owner, name, pr.number, mergeMethod);
      if (result.success) {
        detail = { ...detail, merged: true, state: 'closed' };
        showMergeDialog = false;
      } else {
        actionError = result.message;
      }
    } catch (err) {
      console.error('Failed to merge PR:', err);
      actionError = 'Failed to merge PR';
    } finally {
      actionLoading = false;
    }
  }

  async function handleApprovePR() {
    if (!detail || actionLoading) return;
    actionLoading = true;
    actionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await approvePR(owner, name, pr.number);
      if (result.success) {
        // Reload to get updated reviews
        const data = await getPRDetail(owner, name, pr.number);
        detail = data;
      } else {
        actionError = result.message;
      }
    } catch (err) {
      console.error('Failed to approve PR:', err);
      actionError = 'Failed to approve PR';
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
      const result = await addPRComment(owner, name, pr.number, newComment.trim());
      if (result.success) {
        newComment = '';
        showCommentForm = false;
        // Reload PR detail to get new comment
        const data = await getPRDetail(owner, name, pr.number);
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

  function getReviewStateLabel(state: string): string {
    const states: Record<string, string> = {
      'APPROVED': 'Approved',
      'CHANGES_REQUESTED': 'Changes requested',
      'COMMENTED': 'Commented',
      'DISMISSED': 'Dismissed',
      'PENDING': 'Pending',
    };
    return states[state] || state;
  }

  function getReviewStateClass(state: string): string {
    const classes: Record<string, string> = {
      'APPROVED': 'approved',
      'CHANGES_REQUESTED': 'changes-requested',
      'COMMENTED': 'commented',
      'DISMISSED': 'dismissed',
      'PENDING': 'pending',
    };
    return classes[state] || '';
  }

  function getMergeableLabel(state: string | undefined): string {
    const states: Record<string, string> = {
      'clean': 'Ready to merge',
      'dirty': 'Merge conflicts',
      'unknown': 'Checking...',
      'blocked': 'Blocked',
      'behind': 'Behind base branch',
      'unstable': 'Checks failing',
    };
    return states[state || ''] || 'Unknown';
  }

  function getMergeableClass(state: string | undefined): string {
    const classes: Record<string, string> = {
      'clean': 'mergeable-clean',
      'dirty': 'mergeable-dirty',
      'unknown': 'mergeable-unknown',
      'blocked': 'mergeable-blocked',
      'behind': 'mergeable-behind',
      'unstable': 'mergeable-unstable',
    };
    return classes[state || ''] || 'mergeable-unknown';
  }
</script>

<div class="panel">
  <header class="panel-header">
    <button class="back-btn" onclick={goBack} title="Back" aria-label="Go back to pull requests list">
      <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
        <path fill-rule="evenodd" d="M7.78 12.53a.75.75 0 0 1-1.06 0L2.47 8.28a.75.75 0 0 1 0-1.06l4.25-4.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042L4.81 7h7.44a.75.75 0 0 1 0 1.5H4.81l2.97 2.97a.75.75 0 0 1 0 1.06Z"/>
      </svg>
    </button>
    <div class="header-icon-wrapper">
      <svg class="header-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
        <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
      </svg>
    </div>
    <span class="panel-title">PR #{pr.number}</span>
    <button class="github-btn" onclick={handleOpenOnGitHub} title="Open on GitHub" aria-label="Open pull request on GitHub">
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
      <!-- PR header -->
      <div class="pr-header">
        <div class="pr-badges">
          <div class="pr-state" class:open={detail.state === 'open' && !detail.merged} class:merged={detail.merged} class:closed={detail.state === 'closed' && !detail.merged}>
            {#if detail.merged}
              <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
                <path d="M5.45 5.154A4.25 4.25 0 0 0 9.25 7.5h1.378a2.251 2.251 0 1 1 0 1.5H9.25A5.734 5.734 0 0 1 5 7.123v3.505a2.25 2.25 0 1 1-1.5 0V5.372a2.25 2.25 0 1 1 1.95-.218ZM4.25 13.5a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm8.5-4.5a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5ZM5 3.25a.75.75 0 1 0 0 .005V3.25Z"/>
              </svg>
              Merged
            {:else if detail.state === 'open'}
              <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
                <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354Z"/>
              </svg>
              Open
            {:else}
              <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
                <path d="M3.25 1A2.25 2.25 0 0 1 4 5.372v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.251 2.251 0 0 1 3.25 1Zm9.5 5.5a.75.75 0 0 1 .75.75v3.378a2.251 2.251 0 1 1-1.5 0V7.25a.75.75 0 0 1 .75-.75Zm-2.03-5.273a.75.75 0 0 1 1.06 0l2.5 2.5a.75.75 0 0 1-1.06 1.06L12 3.56v2.69A.75.75 0 0 1 10.5 6V3.56l-1.22 1.22a.75.75 0 0 1-1.06-1.06l2.5-2.5Z"/>
              </svg>
              Closed
            {/if}
          </div>
          {#if detail.draft}
            <span class="draft-badge">Draft</span>
          {/if}
        </div>
        <h2 class="pr-title">{detail.title}</h2>
        <div class="pr-meta">
          {#if detail.user}
            <span class="author">
              {#if detail.user.avatar_url}
                <img src={detail.user.avatar_url} alt={detail.user.login} class="author-avatar" />
              {/if}
              {detail.user.login}
            </span>
          {/if}
          <span class="created-at">opened {formatRelativeTime(detail.created_at)}</span>
        </div>
      </div>

      <!-- Branch info -->
      {#if detail.head && detail.base}
        <div class="branch-info">
          <span class="branch-name">{detail.head.ref}</span>
          <svg class="branch-arrow" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
            <path fill-rule="evenodd" d="M8.22 2.97a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l2.97-2.97H3.75a.75.75 0 0 1 0-1.5h7.44L8.22 4.03a.75.75 0 0 1 0-1.06Z"/>
          </svg>
          <span class="branch-name">{detail.base.ref}</span>
        </div>
      {/if}

      <!-- Diff stats -->
      {#if detail.additions !== undefined || detail.deletions !== undefined}
        <div class="diff-stats">
          {#if detail.additions !== undefined}
            <span class="additions">+{detail.additions}</span>
          {/if}
          {#if detail.deletions !== undefined}
            <span class="deletions">-{detail.deletions}</span>
          {/if}
          {#if detail.changed_files !== undefined}
            <span class="files">{detail.changed_files} file{detail.changed_files !== 1 ? 's' : ''}</span>
          {/if}
        </div>
      {/if}

      <!-- Checks summary -->
      {#if detail.checks_summary.total > 0}
        <div class="checks-summary">
          <span class="checks-label">Checks:</span>
          {#if detail.checks_summary.passing > 0}
            <span class="checks-passing">{detail.checks_summary.passing} passing</span>
          {/if}
          {#if detail.checks_summary.failing > 0}
            <span class="checks-failing">{detail.checks_summary.failing} failing</span>
          {/if}
          {#if detail.checks_summary.pending > 0}
            <span class="checks-pending">{detail.checks_summary.pending} pending</span>
          {/if}
        </div>
      {/if}

      <!-- Mergeable status -->
      {#if detail.state === 'open' && !detail.merged && detail.mergeable_state}
        <div class="merge-status {getMergeableClass(detail.mergeable_state)}">
          {getMergeableLabel(detail.mergeable_state)}
        </div>
      {/if}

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

      <!-- PR body -->
      {#if detail.body}
        <div class="pr-body">
          <div class="body-content">{detail.body}</div>
        </div>
      {/if}

      <!-- Actions -->
      <div class="actions-bar">
        {#if detail.state === 'open' && !detail.merged}
          <button class="action-btn merge-btn" onclick={() => showMergeDialog = true} disabled={actionLoading || detail.mergeable === false} aria-label="Open merge dialog">
            <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
              <path d="M5.45 5.154A4.25 4.25 0 0 0 9.25 7.5h1.378a2.251 2.251 0 1 1 0 1.5H9.25A5.734 5.734 0 0 1 5 7.123v3.505a2.25 2.25 0 1 1-1.5 0V5.372a2.25 2.25 0 1 1 1.95-.218Z"/>
            </svg>
            Merge
          </button>
          <button class="action-btn approve-btn" onclick={handleApprovePR} disabled={actionLoading} aria-label="Approve this pull request">
            <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
              <path fill-rule="evenodd" d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
            </svg>
            Approve
          </button>
          <button class="action-btn close-btn" onclick={handleClosePR} disabled={actionLoading} aria-label="Close this pull request">
            Close
          </button>
        {:else if detail.state === 'closed' && !detail.merged}
          <button class="action-btn reopen-btn" onclick={handleReopenPR} disabled={actionLoading} aria-label="Reopen this pull request">
            Reopen
          </button>
        {/if}
        <button class="action-btn comment-btn" onclick={() => showCommentForm = !showCommentForm} aria-label="Toggle comment form">
          <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
            <path d="M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h2a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h4.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
          </svg>
          Comment
        </button>
      </div>

      {#if actionError}
        <div class="action-error">{actionError}</div>
      {/if}

      <!-- Merge dialog -->
      {#if showMergeDialog}
        <div class="merge-dialog">
          <h3>Merge Pull Request</h3>
          <div class="merge-options">
            <label class="merge-option">
              <input type="radio" bind:group={mergeMethod} value="merge" />
              <span>Create a merge commit</span>
            </label>
            <label class="merge-option">
              <input type="radio" bind:group={mergeMethod} value="squash" />
              <span>Squash and merge</span>
            </label>
            <label class="merge-option">
              <input type="radio" bind:group={mergeMethod} value="rebase" />
              <span>Rebase and merge</span>
            </label>
          </div>
          <div class="merge-dialog-actions">
            <button class="cancel-btn" onclick={() => showMergeDialog = false} aria-label="Cancel merge">Cancel</button>
            <button class="submit-btn" onclick={handleMergePR} disabled={actionLoading} aria-label="Confirm merge">
              {#if actionLoading}
                <span class="spinner small"></span>
              {/if}
              Confirm merge
            </button>
          </div>
        </div>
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
            <button class="cancel-btn" onclick={() => { showCommentForm = false; newComment = ''; }} disabled={submittingComment} aria-label="Cancel comment">
              Cancel
            </button>
            <button class="submit-btn" onclick={handleSubmitComment} disabled={!newComment.trim() || submittingComment} aria-label="Submit comment">
              {#if submittingComment}
                <span class="spinner small"></span>
              {/if}
              Comment
            </button>
          </div>
        </div>
      {/if}

      <!-- Reviews -->
      {#if detail.reviews && detail.reviews.length > 0}
        <div class="reviews-section">
          <h3 class="section-header">Reviews ({detail.reviews.length})</h3>
          <div class="reviews-list">
            {#each detail.reviews as review}
              <div class="review {getReviewStateClass(review.state)}">
                <div class="review-header">
                  {#if review.user}
                    <span class="review-author">
                      {#if review.user.avatar_url}
                        <img src={review.user.avatar_url} alt={review.user.login} class="review-avatar" />
                      {/if}
                      {review.user.login}
                    </span>
                  {/if}
                  <span class="review-state">{getReviewStateLabel(review.state)}</span>
                  <span class="review-time">{formatRelativeTime(review.submitted_at)}</span>
                </div>
                {#if review.body}
                  <div class="review-body">{review.body}</div>
                {/if}
              </div>
            {/each}
          </div>
        </div>
      {/if}

      <!-- Comments -->
      {#if detail.comments && detail.comments.length > 0}
        <div class="comments-section">
          <h3 class="section-header">Comments ({detail.comments.length})</h3>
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
                  <span class="comment-time">{formatRelativeTime(comment.created_at)}</span>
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

  .back-btn, .github-btn {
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

  .back-btn:hover, .github-btn:hover {
    background: rgba(255, 255, 255, 0.1);
    color: var(--text-primary);
  }

  .back-btn svg, .github-btn svg {
    width: 16px;
    height: 16px;
  }

  .github-btn svg {
    width: 14px;
    height: 14px;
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

  .panel-content {
    flex: 1;
    overflow-y: auto;
    padding: 12px;
  }

  .loading-state, .error-state {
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

  /* PR header */
  .pr-header {
    margin-bottom: 12px;
  }

  .pr-badges {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-bottom: 10px;
  }

  .pr-state {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 4px 10px;
    border-radius: 20px;
    font-size: 12px;
    font-weight: 500;
  }

  .pr-state svg {
    width: 14px;
    height: 14px;
  }

  .pr-state.open {
    background: rgba(46, 160, 67, 0.2);
    color: var(--status-success);
  }

  .pr-state.merged {
    background: rgba(136, 87, 229, 0.2);
    color: #a371f7;
  }

  .pr-state.closed {
    background: rgba(248, 81, 73, 0.2);
    color: var(--status-error);
  }

  .draft-badge {
    display: inline-block;
    background: rgba(107, 114, 128, 0.3);
    color: var(--text-secondary);
    font-size: 10px;
    font-weight: 500;
    padding: 2px 6px;
    border-radius: 4px;
    text-transform: uppercase;
  }

  .pr-title {
    font-size: 16px;
    font-weight: 600;
    line-height: 1.4;
    margin: 0 0 8px 0;
    color: var(--text-primary);
  }

  .pr-meta {
    display: flex;
    align-items: center;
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

  /* Branch info */
  .branch-info {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 8px 12px;
    margin-bottom: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
    font-size: 12px;
  }

  .branch-name {
    font-family: var(--font-mono);
    color: var(--text-primary);
    background: rgba(255, 255, 255, 0.08);
    padding: 2px 8px;
    border-radius: 4px;
  }

  .branch-arrow {
    width: 14px;
    height: 14px;
    color: var(--text-secondary);
  }

  /* Diff stats */
  .diff-stats {
    display: flex;
    align-items: center;
    gap: 12px;
    margin-bottom: 12px;
    font-size: 12px;
    font-family: var(--font-mono);
  }

  .additions {
    color: var(--status-success);
  }

  .deletions {
    color: var(--status-error);
  }

  .files {
    color: var(--text-secondary);
  }

  /* Checks summary */
  .checks-summary {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 12px;
    margin-bottom: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 6px;
    font-size: 12px;
  }

  .checks-label {
    color: var(--text-secondary);
  }

  .checks-passing {
    color: var(--status-success);
  }

  .checks-failing {
    color: var(--status-error);
  }

  .checks-pending {
    color: var(--status-warning);
  }

  /* Merge status */
  .merge-status {
    padding: 8px 12px;
    margin-bottom: 12px;
    border-radius: 6px;
    font-size: 12px;
    font-weight: 500;
  }

  .merge-status.mergeable-clean {
    background: rgba(46, 160, 67, 0.15);
    color: var(--status-success);
  }

  .merge-status.mergeable-dirty {
    background: rgba(248, 81, 73, 0.15);
    color: var(--status-error);
  }

  .merge-status.mergeable-blocked,
  .merge-status.mergeable-unstable {
    background: rgba(248, 81, 73, 0.15);
    color: var(--status-error);
  }

  .merge-status.mergeable-behind {
    background: rgba(210, 153, 34, 0.15);
    color: var(--status-warning);
  }

  .merge-status.mergeable-unknown {
    background: rgba(255, 255, 255, 0.06);
    color: var(--text-secondary);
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

  /* PR body */
  .pr-body {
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
    flex-wrap: wrap;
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

  .merge-btn {
    background: rgba(136, 87, 229, 0.15);
    color: #a371f7;
  }

  .merge-btn:hover:not(:disabled) {
    background: rgba(136, 87, 229, 0.25);
  }

  .approve-btn {
    background: rgba(46, 160, 67, 0.15);
    color: var(--status-success);
  }

  .approve-btn:hover:not(:disabled) {
    background: rgba(46, 160, 67, 0.25);
  }

  .close-btn {
    background: rgba(248, 81, 73, 0.15);
    color: var(--status-error);
  }

  .close-btn:hover:not(:disabled) {
    background: rgba(248, 81, 73, 0.25);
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

  /* Merge dialog */
  .merge-dialog {
    margin-bottom: 12px;
    padding: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
    border: 1px solid rgba(136, 87, 229, 0.3);
  }

  .merge-dialog h3 {
    font-size: 13px;
    font-weight: 600;
    margin: 0 0 12px 0;
    color: var(--text-primary);
  }

  .merge-options {
    display: flex;
    flex-direction: column;
    gap: 8px;
    margin-bottom: 12px;
  }

  .merge-option {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 12px;
    color: var(--text-primary);
    cursor: pointer;
  }

  .merge-option input {
    cursor: pointer;
  }

  .merge-dialog-actions {
    display: flex;
    justify-content: flex-end;
    gap: 8px;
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
    transition: background-color 0.15s ease;
  }

  .cancel-btn:hover:not(:disabled) {
    background: rgba(255, 255, 255, 0.06);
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

  /* Reviews section */
  .reviews-section, .comments-section {
    margin-top: 16px;
  }

  .section-header {
    font-size: 13px;
    font-weight: 600;
    color: var(--text-primary);
    margin: 0 0 12px 0;
    padding-bottom: 8px;
    border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  }

  .reviews-list, .comments-list {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .review, .comment {
    padding: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
    border: 1px solid rgba(255, 255, 255, 0.06);
  }

  .review.approved {
    border-left: 3px solid var(--status-success);
  }

  .review.changes-requested {
    border-left: 3px solid var(--status-error);
  }

  .review.commented {
    border-left: 3px solid var(--text-secondary);
  }

  .review-header, .comment-header {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-bottom: 8px;
    flex-wrap: wrap;
  }

  .review-author, .comment-author {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    font-size: 12px;
    font-weight: 500;
    color: var(--text-primary);
  }

  .review-avatar, .comment-avatar {
    width: 18px;
    height: 18px;
    border-radius: 50%;
  }

  .review-state {
    font-size: 11px;
    padding: 2px 6px;
    border-radius: 4px;
    background: rgba(255, 255, 255, 0.08);
    color: var(--text-secondary);
  }

  .review-time, .comment-time {
    font-size: 11px;
    color: var(--text-secondary);
  }

  .review-body, .comment-body {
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
    .back-btn, .github-btn, .action-btn, .cancel-btn, .submit-btn {
      transition: none;
    }

    .spinner {
      animation: none;
    }
  }
</style>
