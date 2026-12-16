import { Button } from "@/components/ui/button";
import { MenuIllustration } from "@/components/menu-illustration";

const repo = "https://github.com/erick-ribeiro/stayup";

const uses = [
  {
    index: "01",
    title: "O tempo que você marca",
    body: "30 min, 1 h, 2 h, 4 h, 8 h, um intervalo seu de até 24 h, ou até você desligar o modo. A tela ainda pode apagar: o que o StayUp segura é o sono do sistema. Com a tampa aberta, isso não pede senha de administrador.",
  },
  {
    index: "02",
    title: "Tampa fechada",
    body: "Um daemon registrado com SMAppService é o único processo autorizado a ligar e desligar o disablesleep. Você aprova em Ajustes do Sistema → Geral → Itens de Início. Se o macOS pedir senha, ela fica no diálogo do sistema. O app não a recebe.",
  },
  {
    index: "03",
    title: "Hotspot pessoal",
    body: "Se a internet cair, três falhas seguidas na checagem da Apple trocam para o hotspot do iPhone. A senha vai para o Keychain (local.stayup.hotspot) e o campo é apagado. Ela não entra em arquivo, ajuste, registro nem neste repositório.",
  },
];

export default function Home() {
  return (
    <>
      <a
        href="#conteudo"
        className="sr-only focus:not-sr-only focus:absolute focus:top-3 focus:left-3 focus:z-50 focus:rounded-md focus:bg-primary focus:px-3 focus:py-2 focus:text-primary-foreground"
      >
        Ir para o conteúdo
      </a>
      <header className="border-b border-[#3a342c] bg-[#2a2724] text-[#f4efe6]">
        <div className="mx-auto flex h-12 max-w-5xl items-center justify-between gap-4 px-5">
          <a href="#conteudo" className="font-heading text-lg tracking-tight">
            StayUp
          </a>
          <nav className="flex items-center gap-5 text-sm text-[#d9d0c4]">
            <a className="hover:text-white" href="#aviso">
              Calor
            </a>
            <a className="hover:text-white" href="#instalar">
              Instalar
            </a>
            <a className="hover:text-white" href={repo}>
              Código
            </a>
          </nav>
        </div>
      </header>
      <main id="conteudo" className="flex-1">
        <section className="mx-auto grid max-w-5xl items-center gap-12 px-5 py-16 md:grid-cols-[minmax(0,1fr)_22.5rem] md:py-24">
          <div>
            <p className="text-sm font-medium tracking-wide text-[#8a4b32]">
              App de barra de menus · macOS 26
            </p>
            <h1 className="mt-3 max-w-xl text-4xl leading-[1.05] font-medium tracking-tight text-balance md:text-6xl">
              O Mac fica acordado pelo tempo que você marcar.
            </h1>
            <p className="mt-5 max-w-xl text-lg leading-relaxed text-muted-foreground">
              O StayUp mora na barra de menus. Ele segura o sono, inclusive
              com a tampa fechada, e entra no hotspot pessoal do iPhone se o
              Wi-Fi perder a internet. Uso pessoal: sem App Store e sem
              assinatura. Você compila no Xcode.
            </p>
            <div className="mt-8 flex flex-col gap-3 sm:flex-row">
              <Button
                nativeButton={false}
                size="lg"
                className="h-11 px-4 text-[15px]"
                render={<a href={repo} />}
              >
                Ver o código no GitHub
              </Button>
              <Button
                nativeButton={false}
                variant="outline"
                size="lg"
                className="h-11 bg-transparent px-4 text-[15px]"
                render={<a href="#instalar" />}
              >
                Como instalar
              </Button>
            </div>
          </div>
          <MenuIllustration />
        </section>

        <section className="border-t border-border bg-card/60">
          <div className="mx-auto max-w-5xl px-5 py-16">
            <h2 className="text-3xl font-medium tracking-tight md:text-4xl">
              Para que serve
            </h2>
            <ol className="mt-10 divide-y divide-border border-y border-border">
              {uses.map((item) => (
                <li
                  key={item.index}
                  className="grid gap-3 py-6 md:grid-cols-[4.5rem_minmax(0,14rem)_minmax(0,1fr)] md:gap-8"
                >
                  <span className="font-mono text-sm text-[#8a4b32]">
                    {item.index}
                  </span>
                  <h3 className="text-2xl font-medium tracking-tight">
                    {item.title}
                  </h3>
                  <p className="leading-relaxed text-muted-foreground">
                    {item.body}
                  </p>
                </li>
              ))}
            </ol>
          </div>
        </section>

        <section id="aviso" className="bg-[#5c2e22] text-[#f8efe6]">
          <div className="mx-auto max-w-5xl px-5 py-16 md:py-20">
            <p className="font-mono text-sm tracking-wide text-[#e7b089]">
              Aviso de calor
            </p>
            <h2 className="mt-3 max-w-3xl text-4xl leading-[1.08] font-medium tracking-tight text-balance md:text-5xl">
              Não coloque o Mac na mochila.
            </h2>
            <p className="mt-5 max-w-2xl text-lg leading-relaxed text-[#f3d7c4]">
              Com a tampa fechada e o sono desligado, o Mac continua
              trabalhando sem a ventilação de uma tampa aberta. Ele esquenta
              mais. Não o deixe na mochila, na cama ou em qualquer lugar
              fechado enquanto o StayUp estiver ativo.
            </p>
          </div>
        </section>

        <section id="instalar" className="mx-auto max-w-5xl px-5 py-16 md:py-20">
          <h2 className="text-3xl font-medium tracking-tight md:text-4xl">
            Instalar a partir do GitHub
          </h2>
          <p className="mt-4 max-w-2xl leading-relaxed text-muted-foreground">
            Não há binário para baixar. O projeto usa só frameworks da Apple.
            Requisitos: Mac com Apple Silicon, macOS 26 e Xcode 26.
          </p>
          <ol className="mt-8 space-y-6">
            <li>
              <p className="font-medium">1. Clone o repositório</p>
              <pre className="mt-2 overflow-x-auto rounded-xl border border-border bg-[#2a2724] p-4 font-mono text-sm leading-relaxed text-[#f4efe6]">
                <code>{`git clone ${repo}.git
cd stayup
open StayUp.xcodeproj`}</code>
              </pre>
            </li>
            <li>
              <p className="font-medium">2. Compile no Xcode</p>
              <p className="mt-1 max-w-2xl leading-relaxed text-muted-foreground">
                Esquema StayUp, destino My Mac, e Run (⌘R). O ícone da lua
                aparece na barra de menus. Para o primeiro teste da interface,
                a assinatura local que já vem no projeto basta.
              </p>
            </li>
            <li>
              <p className="font-medium">3. Tampa fechada pede assinatura estável</p>
              <p className="mt-1 max-w-2xl leading-relaxed text-muted-foreground">
                “Sign to Run Locally” troca a cada compilação e o macOS esquece
                o daemon. Use o seu Apple ID no Xcode, ou um certificado local
                de code signing, nos três alvos. O passo a passo está no{" "}
                <a
                  className="underline decoration-[#c4a48a] underline-offset-4 hover:decoration-[#8a4b32]"
                  href={`${repo}#compilar-e-testar-agora`}
                >
                  README
                </a>
                .
              </p>
            </li>
          </ol>
        </section>

        <section id="desinstalar" className="border-t border-border">
          <div className="mx-auto max-w-5xl px-5 py-16">
            <h2 className="text-3xl font-medium tracking-tight md:text-4xl">
              Tirar do Mac
            </h2>
            <p className="mt-4 max-w-2xl leading-relaxed text-muted-foreground">
              Pelo app: Preferências → Geral → Desinstalar StayUp. Isso
              encerra a sessão, remove o daemon, o agente de login e o item de
              abrir no login, apaga as senhas do Keychain e restaura o sono.
              Depois, arraste /Applications/StayUp.app para o Lixo.
            </p>
            <p className="mt-4 max-w-2xl leading-relaxed text-muted-foreground">
              Se o app já não abrir, três coisas precisam sair: o flag
              disablesleep de volta a 0, o helper{" "}
              <code className="font-mono text-sm text-foreground">
                local.stayup.helper
              </code>{" "}
              e o agente de login{" "}
              <code className="font-mono text-sm text-foreground">
                local.stayup.logincheck
              </code>
              .
            </p>
            <pre className="mt-4 overflow-x-auto rounded-xl border border-border bg-[#2a2724] p-4 font-mono text-sm leading-relaxed text-[#f4efe6]">
              <code>{`sudo /usr/bin/pmset -a disablesleep 0
launchctl bootout system/local.stayup.helper 2>/dev/null || true
launchctl bootout "gui/$(id -u)/local.stayup.logincheck" 2>/dev/null || true`}</code>
            </pre>
            <p className="mt-4 max-w-2xl text-sm leading-relaxed text-muted-foreground">
              O StayUp não instala regra de sudoers. Confirme com{" "}
              <code className="font-mono text-foreground">
                pmset -g | grep SleepDisabled
              </code>{" "}
              que o valor voltou para 0. O restante, inclusive preferências e
              uma regra antiga feita à mão, está no{" "}
              <a
                className="underline decoration-[#c4a48a] underline-offset-4 hover:decoration-[#8a4b32]"
                href={`${repo}#desinstalar-por-completo`}
              >
                README
              </a>
              .
            </p>
          </div>
        </section>
      </main>
      <footer className="border-t border-border">
        <div className="mx-auto flex max-w-5xl flex-col gap-2 px-5 py-8 text-sm text-muted-foreground sm:flex-row sm:items-center sm:justify-between">
          <p>StayUp. A página mora em site/ neste repositório.</p>
          <a className="underline underline-offset-4 hover:text-foreground" href={repo}>
            github.com/erick-ribeiro/stayup
          </a>
        </div>
      </footer>
    </>
  );
}
