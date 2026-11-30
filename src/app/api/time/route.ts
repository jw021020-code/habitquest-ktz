import { NextResponse, connection } from 'next/server';

export async function GET() {
  await connection();
  const now = new Date();

  return NextResponse.json(
    {
      nowIso: now.toISOString(),
      nowMs: now.getTime(),
    },
    {
      headers: {
        'Cache-Control': 'no-store, no-cache, must-revalidate, proxy-revalidate',
        Pragma: 'no-cache',
        Expires: '0',
      },
    }
  );
}
