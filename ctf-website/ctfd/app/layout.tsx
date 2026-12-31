
import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "SUASCTF | CTF Platform",
  description:
    "SUASCTF",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
