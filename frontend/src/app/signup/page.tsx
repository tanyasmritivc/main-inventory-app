"use client";

import { Suspense } from "react";
import { SignupEntry } from "@/components/onboarding/signup-flow";

export default function SignUpPage() {
  return (
    <Suspense fallback={null}>
      <SignupEntry />
    </Suspense>
  );
}
