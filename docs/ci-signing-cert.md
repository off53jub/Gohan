# CI 用の開発用証明書を1枚だけ作り置きする

## なぜ
アーカイブのたびに Xcode が Apple で開発用の証明書（Apple Development）を新しく作り、
ジョブの最後に `asc.py revoke-own-cert` がそれを失効させていた。
そのたびに Apple から「Your Certificate Has Been Revoked」のメールが届く。

証明書を1枚だけ作って Secrets に入れておくと、CI はそれを使い回すので、
新しく作ることも失効させることもなくなり、メールが止まる。

Secrets が無いあいだは今までどおり（作って最後に片づける）動くので、先にマージしても壊れない。

## 手順（Mac のターミナルで、1回だけ）

1. 鍵と CSR を作る

   ```sh
   mkdir -p ~/ci-cert && cd ~/ci-cert
   openssl genrsa -out ci_dev.key 2048
   openssl req -new -key ci_dev.key -out ci_dev.csr -subj "/CN=CI Development/C=JP"
   ```

2. https://developer.apple.com/account/resources/certificates/list で「＋」→
   **Apple Development** → `ci_dev.csr` をアップロード → できた `.cer` をダウンロードして `~/ci-cert/ci_dev.cer` に置く。
   （ポータルで作ると名前が「Created via API」にならないので、どのアプリの CI の片づけにも消されない）

3. p12 にまとめる（パスワードは自分で決める）

   ```sh
   cd ~/ci-cert
   openssl x509 -inform der -in ci_dev.cer -out ci_dev.pem
   openssl pkcs12 -export -inkey ci_dev.key -in ci_dev.pem -out ci_dev.p12 \
     -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES -macalg sha1
   ```

4. 同じ証明書を3つのリポジトリの Secrets に入れる

   ```sh
   cd ~/ci-cert
   for repo in Futari Gohan Applewatch; do
     base64 -i ci_dev.p12 | gh secret set CI_DEV_CERT_P12 --repo off53jub/$repo
     gh secret set CI_DEV_CERT_PASSWORD --repo off53jub/$repo   # 3で決めたパスワードを貼る
   done
   ```

5. `~/ci-cert` は消すか、パスワード付きの場所にしまう（鍵が入っているため）。

## 確かめ方
次のビルドのログの「作り置きの開発用の証明書を入れる」に「入れました」と出て、
そのあと Apple から失効のメールが来なければ成功。
「未設定」「読めませんでした」と出たときは今までどおり動いている（メールは来る）。

## 注意
- 証明書の期限は1年。切れる前に同じ手順で作り直して Secrets を入れ替える。
- TotalCoord にも同じ `asc.py` の片づけが入っているなら、同じ変更を入れないとそちらは今までどおりメールが来る。
  ポータルで作った証明書なら TotalCoord の片づけに消されることはない。
