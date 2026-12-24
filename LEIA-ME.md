# Claude na Being: versão para hospedar, com Entrar com o Google

Esta pasta tem o curso completo, com o mesmo conteúdo da página no Claude, e uma tela de entrada com o botão **Entrar com o Google**. Só contas @being.com.br têm acesso. Na primeira vez que alguém entra, o cadastro é feito automaticamente com o nome e o e-mail da conta Google da pessoa, e cada aluno tem o próprio progresso salvo.

O curso não tem senha própria: quem confere a identidade é o Google. Os cadastros e o progresso ficam no **Supabase**, que tem plano gratuito.

## Arquivos
- `index.html`: o curso com a tela de entrada.
- `config.js`: onde você cola o endereço e a chave do Supabase.
- `supabase.sql`: cria as tabelas, as regras de acesso e o bloqueio de contas de fora da Being.

## Como a restrição à Being funciona (três travas)
1. **No Google:** o app do Google fica como **Interno**, então só contas da organização being.com.br conseguem autorizar.
2. **Na página:** o botão já abre o Google pedindo uma conta being.com.br. Se alguém entrar com outra conta, a página encerra a sessão na hora.
3. **No banco:** o Supabase recusa criar qualquer conta que não termine em @being.com.br, mesmo que alguém tente burlar a página.

## Passo a passo

### 1. Criar o banco no Supabase
1. Crie uma conta em supabase.com e clique em **New project**. Escolha a região **South America (São Paulo)**.
2. No projeto, abra **SQL Editor**, clique em **New query**, cole todo o conteúdo de `supabase.sql` e clique em **Run**.
3. Abra **Authentication > Sign In / Providers > Google** e copie o endereço de **Callback URL**. Ele é parecido com `https://xxxx.supabase.co/auth/v1/callback`. Deixe essa aba aberta.

### 2. Criar o acesso no Google Cloud
Entre em console.cloud.google.com com a sua conta **@being.com.br**. Este passo não exige ativar faturamento nem cadastrar cartão. Os nomes dos menus podem variar um pouco.
1. Crie um projeto novo dentro da organização **being.com.br**, por exemplo "Curso Claude na Being".
2. Em **APIs e serviços > Tela de permissão OAuth**, escolha o tipo de usuário **Interno**, preencha o nome do app ("Claude na Being") e o seu e-mail de suporte, e salve.
3. Em **APIs e serviços > Credenciais**, clique em **Criar credenciais > ID do cliente OAuth** e escolha **Aplicativo da Web**.
4. Em **Origens JavaScript autorizadas**, coloque o endereço do site, por exemplo `https://curso.being.com.br`.
5. Em **URIs de redirecionamento autorizados**, cole a **Callback URL** que você copiou do Supabase.
6. Clique em **Criar** e copie o **ID do cliente** e a **Chave secreta do cliente**.

Se a opção **Interno** não aparecer, ou o projeto não puder ficar na organização being.com.br, quem administra o Google Workspace da Being precisa liberar ou fazer este passo. Sem o tipo Interno, a trava 1 deixa de existir, mas as travas 2 e 3 continuam bloqueando contas de fora.

### 3. Ligar o Google no Supabase
1. Volte em **Authentication > Sign In / Providers > Google**, ligue **Enable Sign in with Google**, cole o **Client ID** e o **Client Secret** e salve.
2. Em **Sign In / Providers > Email**, desligue o provedor de e-mail. Assim ninguém cria conta com e-mail e senha por fora.
3. Em **Authentication > URL Configuration**, coloque o endereço do site em **Site URL** e o mesmo endereço em **Redirect URLs**.

### 4. Ligar o site ao banco
1. Em **Project Settings > API**, copie a **Project URL** e a chave **anon public**.
2. Cole as duas em `config.js`. A chave anon pode ficar pública, porque quem protege os dados são as regras do `supabase.sql`. Nunca coloque a chave **service_role** no site.

### 5. Publicar
O site é só arquivos estáticos. Suba a pasta inteira em qualquer hospedagem: Netlify, Vercel, GitHub Pages ou o servidor da Being. O endereço precisa ser **https** e o mesmo que você colocou no Google e no Supabase.

### 6. Virar instrutor
Entre no site uma vez com a sua conta da Being e depois rode no **SQL Editor** do Supabase:

    update public.perfis set papel = 'instrutor' where email = 'seu.email@being.com.br';

Com isso, todas as etapas ficam liberadas para você revisar.

## Acompanhar a turma
No Supabase, em **Table Editor**, a visão **turma** mostra o nome, o e-mail, quantos itens cada pessoa marcou e a última atividade. Só quem entra no painel do Supabase vê essa lista.

## Tirar o acesso de alguém
Em **Authentication > Users**, abra o usuário e exclua. O perfil e o progresso saem junto. Quem sai da Being e perde a conta Google da empresa também deixa de conseguir entrar.
