import { redirect } from "next/navigation";
import { GroupChoice } from "@/components/group-picker";
import { Backdrop } from "@/components/glass/backdrop";
import { Toaster } from "@/components/toaster";
import { getMe } from "@/lib/me";

export const metadata = { title: "Welcome · Due" };

/** First sign-in: pick your group (only for batches split into groups). */
export default async function Welcome() {
  const { profile } = await getMe();
  if (!profile.groups.length || profile.group_name) redirect("/");
  const first = profile.name?.split(" ")[0] ?? "there";

  return (
    <main className="relative mx-auto flex min-h-dvh max-w-3xl flex-col items-center justify-center px-6 py-16 text-center">
      <Backdrop />
      {/* eslint-disable-next-line @next/next/no-img-element -- static app icon */}
      <img src="/icons/due-192.png" alt="" width={64} height={64} className="mb-6 size-16 rounded-[18px] ring-1 ring-white/10" />
      <h1 className="text-chrome text-4xl font-bold tracking-tight md:text-6xl">Hi {first}, which group are you in?</h1>
      <p className="mt-3 mb-10 max-w-md text-neutral-400">You&apos;ll see deadlines for your group and for everyone. You can change this later in Settings.</p>
      <GroupChoice groups={profile.groups} />
      <Toaster />
    </main>
  );
}
