This is a [Next.js](https://nextjs.org) project bootstrapped with [`create-next-app`](https://nextjs.org/docs/app/api-reference/cli/create-next-app).

## Supabase registration profiles

The registration page creates a Supabase Auth user and stores the submitted name in user metadata. Apply [`supabase/migrations/20261223214500_create_signup_profiles.sql`](./supabase/migrations/20261223214500_create_signup_profiles.sql) in the Supabase SQL Editor to create a matching `public.profiles` row for new users and backfill existing Auth users that do not have one. New profiles start with the `user` role and `pending` status.

## Customs officer practice exam

The exam supports random 10-, 20-, 30-, and 40-question attempts, a full 200-question attempt, and topic-specific practice. To update an existing Supabase project that already has the practice exam seeded, apply [`supabase/migrations/20261224190000_customs_exam_selection.sql`](./supabase/migrations/20261224190000_customs_exam_selection.sql) in the SQL Editor. For a fresh project, apply migrations in filename order.

The question-topic mapping is maintained in [`src/data/customs-officer-topic-groups.json`](./src/data/customs-officer-topic-groups.json). Run `npm run build:customs-exam-selection-migration` after changing that mapping to regenerate the database migration.

## Getting Started

First, run the development server:

```bash
npm run dev
# or
yarn dev
# or
pnpm dev
# or
bun dev
```

Open [http://localhost:3000](http://localhost:3000) with your browser to see the result.

You can start editing the page by modifying `app/page.tsx`. The page auto-updates as you edit the file.

This project uses [`next/font`](https://nextjs.org/docs/app/building-your-application/optimizing/fonts) to automatically optimize and load [Geist](https://vercel.com/font), a new font family for Vercel.

## Learn More

To learn more about Next.js, take a look at the following resources:

- [Next.js Documentation](https://nextjs.org/docs) - learn about Next.js features and API.
- [Learn Next.js](https://nextjs.org/learn) - an interactive Next.js tutorial.

You can check out [the Next.js GitHub repository](https://github.com/vercel/next.js) - your feedback and contributions are welcome!

## Deploy on Vercel

The easiest way to deploy your Next.js app is to use the [Vercel Platform](https://vercel.com/new?utm_medium=default-template&filter=next.js&utm_source=create-next-app&utm_campaign=create-next-app-readme) from the creators of Next.js.

Check out our [Next.js deployment documentation](https://nextjs.org/docs/app/building-your-application/deploying) for more details.
