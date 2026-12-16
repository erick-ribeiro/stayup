import { Coffee, Power, Thermometer, Wifi } from "lucide-react";

export function MenuIllustration() {
  return (
    <figure className="w-full max-w-[22.5rem]">
      <div className="overflow-hidden rounded-2xl border border-[#3a342c] bg-[#2a2724] text-[#f4efe6] shadow-[0_24px_60px_-28px_rgba(48,28,16,0.65)]">
        <div className="flex items-center justify-between px-3 py-1.5 text-[11px] tracking-wide text-[#d9d0c4]">
          <span className="font-medium text-[#f7f1e8]">StayUp</span>
          <span>barra de menus</span>
        </div>
        <div className="space-y-2.5 bg-[#f7f1e8] p-3 text-[#241c16]">
          <div className="rounded-[22px] border border-[#e4d8c8] bg-white/70 p-3.5 shadow-[inset_0_1px_0_rgba(255,255,255,0.8)]">
            <div className="flex items-center gap-3">
              <Coffee className="size-7 shrink-0" aria-hidden="true" />
              <div>
                <p className="text-sm font-semibold leading-none">Acordado</p>
                <p className="mt-1 font-mono text-3xl font-semibold tracking-tight tabular-nums">
                  1:42:08
                </p>
                <p className="text-xs text-[#6d6256]">Tampa fechada protegida</p>
              </div>
            </div>
            <div className="mt-3 grid gap-1.5" aria-hidden="true">
              <span className="rounded-lg border border-[#e4d8c8] bg-white/80 px-2 py-1.5 text-center text-xs">
                Desligar
              </span>
              <span className="rounded-lg border border-[#e4d8c8] bg-white/80 px-2 py-1.5 text-center text-xs">
                Estender 30 min
              </span>
            </div>
          </div>
          <div className="flex gap-2 rounded-2xl border border-[#e7c7a4] bg-[#f8e7d4] px-3 py-2.5 text-xs leading-snug">
            <Thermometer className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
            <p>Com a tampa fechada o Mac esquenta. Não o coloque na mochila.</p>
          </div>
          <div className="flex items-center gap-2.5 rounded-2xl border border-[#e4d8c8] bg-white/70 px-3 py-2.5">
            <Wifi className="size-4 shrink-0" aria-hidden="true" />
            <div className="min-w-0">
              <p className="truncate text-sm font-medium">Hotspot</p>
              <p className="text-xs text-[#6d6256]">Conectado ao hotspot.</p>
            </div>
            <span className="ml-auto text-[11px] font-semibold text-[#6d6256]">
              Hotspot
            </span>
          </div>
          <div className="flex items-center justify-between px-1 text-[11px] text-[#6d6256]">
            <span className="inline-flex items-center gap-1">
              <Power className="size-3" aria-hidden="true" />
              Na tomada
            </span>
            <span>Preferências · Sair</span>
          </div>
        </div>
      </div>
      <figcaption className="mt-3 text-sm leading-relaxed text-muted-foreground">
        Ilustração do painel, no estado em que a tampa fechada está protegida.
        O app de verdade fica na barra de menus do Mac.
      </figcaption>
    </figure>
  );
}
