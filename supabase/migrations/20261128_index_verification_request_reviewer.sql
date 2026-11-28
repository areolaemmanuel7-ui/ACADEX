-- Support reviewer-based verification queue lookups and joins.
CREATE INDEX IF NOT EXISTS acadex_verification_requests_reviewer_id_idx
  ON public.acadex_verification_requests (reviewer_id);
