# StayUp

StayUp é um app de barra de menus para o seu Mac. Ele mantém a máquina acordada pelo tempo que você escolhe, inclusive com a tampa fechada, e entra no hotspot do seu iPhone se o Wi-Fi perder a internet.

Uso pessoal. Sem App Store e sem assinatura paga. Você compila no Xcode e roda no seu Mac.

Código: https://github.com/erick-ribeiro/stayup

Página pública, mantida neste repositório: https://stayup.erick.page

## Aviso de calor

Com a tampa fechada e o sono desligado, o Mac continua trabalhando sem a ventilação de uma tampa aberta. **Ele esquenta mais.** Não o deixe na mochila, na cama ou em qualquer lugar fechado enquanto o StayUp estiver ativo.

## Requisitos

- Mac com Apple Silicon
- macOS 26 (Tahoe) ou superior
- Xcode 26

Não há dependências de terceiros. O projeto usa só frameworks da Apple.

## Compilar e testar agora

1. Abra `StayUp.xcodeproj`.
2. Se o Xcode oferecer atualizar os ajustes recomendados do projeto, aceite.
3. Esquema **StayUp**, destino **My Mac**.
4. O projeto já assina localmente (`Sign to Run Locally`, identidade ad hoc). Para o primeiro teste da interface, não troque isso.
5. Run (⌘R).

O ícone `moon.zzz` aparece na barra de menus. Se o macOS o esconder, vá em Ajustes do Sistema → Mesa e Dock → Barra de menus e ative o StayUp.

### Teste com a tampa aberta (não precisa do serviço de fundo)

1. Abra o painel e toque em **30 min**.
2. O ícone passa a ser a xícara, com o tempo restante.
3. No Terminal:

   ```bash
   pmset -g assertions | grep -A3 StayUp
   ```

   Deve aparecer uma assertion `PreventSystemSleep` chamada StayUp. A tela ainda pode apagar. Isso é de propósito: gasta menos e esquenta menos.
4. Toque em **Desligar**. A assertion some.
5. Saia pelo botão **Sair** do painel. A assertion também some, porque ela pertence ao processo.

Esse caminho não pede senha de administrador.

### Teste com a tampa fechada

O `disablesleep` fica gravado no sistema. Ele sobrevive a um crash e a um reinício até alguém voltar para 0. Por isso o StayUp usa um daemon root, registrado com `SMAppService`, que é o único processo autorizado a executar:

- `/usr/bin/pmset -a disablesleep 1`
- `/usr/bin/pmset -a disablesleep 0`

O app não vê a sua senha. Se o macOS pedir, o diálogo é do sistema, em Itens de Início.

Para esse modo, a assinatura precisa ser estável entre um build e outro. “Sign to Run Locally” troca a assinatura a cada compilação e o macOS esquece o daemon. Escolha um dos dois caminhos, nos três alvos (StayUp, StayUpHelper e StayUpLoginCheck):

1. **Apple ID no Xcode.** Signing automático, o seu Personal Team. O Team ID permanece quando o certificado renova.
2. **Certificado local, sem conta de desenvolvedor.** No Acesso às Chaves: Assistente de Certificados → Criar um certificado → nome `StayUp Local`, tipo Code Signing. Confie nele para assinatura de código. No Xcode, use esse certificado nos três alvos.

Depois:

1. Product → Archive, ou copie o `.app` de Debug para `/Applications/StayUp.app` e abra **essa** cópia. O registro do daemon aponta para o caminho do app. Mover o app depois exige registrar de novo.
2. No painel, ou em Preferências → Energia, toque em **Registrar serviço e abrir Itens de Início**.
3. Em Ajustes do Sistema → Geral → Itens de Início, ative o StayUp.
4. Volte ao app, atualize o estado e inicie uma sessão. O painel deve dizer **Tampa fechada protegida**.
5. Confira:

   ```bash
   pmset -g | grep SleepDisabled
   ```

   O valor fica `1` só enquanto a sessão existe.
6. Desligue o modo, saia do app, ou force o encerramento (⌘⌥⎋). Em seguida o valor volta para `0`. No crash, o daemon vê a conexão cair e restaura na hora. No próximo boot, o daemon sobe antes do login e força `0` de novo. Um agente de login confere outra vez se o app não estiver aberto.

O StayUp passa a ser dono desse flag. Em todo boot ele volta para `0`, mesmo que você o tenha ligado à mão para outra coisa.

Se o Xcode recusar a compilação por causa de Hardened Runtime com assinatura ad hoc, desmarque **Enable Hardened Runtime** só no teste da interface. Para o daemon, volte a ligar e use o certificado estável.

## Primeiro uso

Na primeira abertura, uma janela explica o calor, o serviço de fundo, a Localização e as notificações.

- **Localização** não rastreia você. Desde o Catalina o macOS esconde o nome da rede Wi-Fi de um app sem essa permissão. Sem ela, o StayUp não distingue a rede principal do hotspot.
- **Notificações** são o aviso de 5 minutos, com o botão **Estender 30 min**, e os alertas do hotspot.
- **Só funcionar na tomada** começa ligado. Na bateria, o modo não arma. Se o cabo sair no meio, o modo desliga. Com a opção desligada, o limite (padrão 20%) desliga o modo fora da tomada.
- **Até eu desligar** significa até você desativar o StayUp, não até desligar o Mac. Não há aviso de 5 minutos nesse modo.
- A sessão não continua depois que você sai, o app cai ou o Mac reinicia.

## Rede

Em Preferências → Rede:

1. Nome do hotspot (o do iPhone) e a senha. A senha vai para o Keychain (`local.stayup.hotspot`) e o campo é apagado. Ela não entra em arquivo, ajuste ou registro.
2. Nome da rede principal, opcional. A senha dela também é opcional e fica no Keychain. Sem senha, a volta pede para o macOS entrar na rede que ele já conhece.
3. Ligue **Conectar se a internet cair**. O padrão é uma checagem a cada 30 segundos em `https://www.apple.com/library/test/success.html`. Três falhas seguidas trocam para o hotspot. Se ele não aparecer no scan, o app tenta de novo em 30 s, 1 min, 2 min e 5 min, e avisa uma vez.
4. **Testar conexão com o hotspot** faz a troca na hora, sem esperar as falhas.

O registro em Preferências → Geral mostra queda, troca e horário. Sem senha.

## Desinstalar por completo

A desinstalação tira três coisas: o flag `disablesleep` (volta para 0), o daemon `local.stayup.helper` e o agente de login `local.stayup.logincheck`.

Pelo app: Preferências → Geral → **Desinstalar StayUp**. Isso encerra a sessão, remove o daemon, o agente de login e o item de abrir no login, apaga as senhas do Keychain, apaga o registro e restaura o sono. Depois arraste `/Applications/StayUp.app` para o Lixo.

Pelo Terminal, se o app já não abrir:

```bash
sudo /usr/bin/pmset -a disablesleep 0
sudo rm -f /etc/sudoers.d/stayup
launchctl bootout system/local.stayup.helper 2>/dev/null || true
launchctl bootout "gui/$(id -u)/local.stayup.logincheck" 2>/dev/null || true
rm -rf "$HOME/Library/Application Support/StayUp"
rm -f "$HOME/Library/Preferences/local.stayup.plist"
rm -rf /Applications/StayUp.app
```

O StayUp não instala regra de sudoers. O `rm` acima só apaga uma regra se você tiver criado `/etc/sudoers.d/stayup` à mão. Confira antes que o arquivo contém só os dois comandos `pmset -a disablesleep`. Há também um botão em Preferências → Geral quando esse arquivo existe. A senha, se pedida, fica no diálogo do sistema.

No Acesso às Chaves, os itens genéricos de serviço `local.stayup.hotspot` e `local.stayup.primary` somem com a desinstalação pelo app. Se restar algum, apague por lá.

Confirme o sono:

```bash
pmset -g | grep SleepDisabled
```

O valor tem de ser `0`.

## Testes automáticos

No Xcode, ⌘U roda a lógica que não precisa de hardware: os únicos argumentos aceitos pelo `pmset`, a leitura de `SleepDisabled`, a contagem de falhas, o backoff, o formato do tempo e a ausência de campo de senha no registro.

## Como o código está organizado

- `PowerManager` — sessão, assertion, bateria e o prazo
- `PrivilegedHelper` — registro do daemon e a conversa XPC
- `NetworkMonitor` — checagem de internet e a decisão de trocar
- `HotspotConnector` — scan e associação via CoreWLAN
- `Settings` — preferências e a janela Energia, Rede, Geral

O daemon (`StayUpHelper`) só roda `pmset`. Ele não vê a senha do Wi-Fi. O agente `StayUpLoginCheck` roda no login e, se o StayUp não estiver aberto, pede ao daemon para deixar `disablesleep` em 0.

## Página pública

A página na raiz deste repositório explica o app, o aviso de calor e como compilar a partir deste repositório. Ela não mantém o Mac acordado. Isso continua sendo o binário compilado no Xcode. A mesma página também está em `site/`.

```bash
npm install
npm run dev
```

O endereço publicado é https://stayup.erick.page. O código do app e desta página está em https://github.com/erick-ribeiro/stayup.
