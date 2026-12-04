-- Adds sixteen more built-in communities. Run once in the Supabase SQL Editor,
-- after the earlier migrations. Safe to rerun: existing rows are skipped.
insert into public.hobbies (id, name) values
  ('hiking', 'Hiking'), ('yoga', 'Yoga'),
  ('basketball', 'Pickup basketball'), ('cooking', 'Home cooking'),
  ('books', 'Book club'), ('gaming', 'Board games'),
  ('coding', 'Hobby coding'), ('sketching', 'Sketching'),
  ('chess', 'Chess'), ('fishing', 'Fishing'),
  ('cycling', 'Cycling'), ('knitting', 'Knitting'),
  ('birding', 'Birdwatching'), ('skateboarding', 'Skateboarding'),
  ('languages', 'Language learning'), ('singing', 'Singing')
on conflict do nothing;
