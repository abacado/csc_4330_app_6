-- Authors can delete their own posts. Replies are removed with the post
-- through the existing on delete cascade on community_comments.post_id.
grant delete on public.community_posts to authenticated;

drop policy if exists "Authors can delete own posts" on public.community_posts;
create policy "Authors can delete own posts" on public.community_posts
  for delete to authenticated
  using (author_id = (select auth.uid()));
