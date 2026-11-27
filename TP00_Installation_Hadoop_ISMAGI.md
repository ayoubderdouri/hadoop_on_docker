## TP 00 - Installation d'Apache Hadoop 3.5.0

Cluster pseudo-distribué sous Ubuntu dans VirtualBox

Module : Big Data et bases de données NoSQL

Établissement : ISMAGI

Enseignant : Pr AISSA Mohamed Khalil

Année universitaire : 2026-2027

## Objectifs du TP

À la fin de ce guide, l'étudiant doit être capable de préparer Ubuntu, installer Java et Hadoop, configurer HDFS et YARN sur une seule machine, démarrer les démons, vérifier les interfaces web et arrêter proprement la plateforme.

Ce document décrit une installation pédagogique pseudo-distribuée : tous les composants s'exécutent dans une seule machine virtuelle, mais dans des processus Java séparés. Les sorties de terminal présentées sont illustratives ; elles peuvent varier légèrement selon le nom d'utilisateur et la machine.

## Prérequis et matériel

- Un ordinateur Windows avec VirtualBox fonctionnel.
- Une machine virtuelle Ubuntu 64 bits déjà installée et connectée à Internet.
- Ressources conseillées : 4 Go de RAM pour Ubuntu, 2 vCPU et au moins 25 Go d'espace libre. Avec 8 Go de RAM sur le PC hôte, attribuer 4 Go à la VM sans dépasser environ la moitié de la mémoire disponible.
- Un compte Ubuntu autorisé à utiliser sudo.
- Une connexion Internet stable. L'archive Hadoop dépasse plusieurs centaines de mégaoctets ; un débit de 200 Ko/s peut rendre le téléchargement long sans indiquer une erreur.

## Architecture installée

Le NameNode et le DataNode fournissent HDFS. Le ResourceManager et le NodeManager fournissent YARN. Le SecondaryNameNode crée des checkpoints des métadonnées ; il n'est pas un NameNode de secours. Le facteur de réplication sera fixé à 1 car il n'existe qu'un seul DataNode.

## 1. Activer le copier-coller entre Windows et Ubuntu

But : faciliter la saisie des commandes sans les retaper.

Dans VirtualBox, arrêter la VM si nécessaire, puis ouvrir Configuration &gt; Général &gt; Avancé. Régler Presse-papiers partagé sur Bidirectionnel. Démarrer Ubuntu, puis choisir Périphériques &gt; Insérer l'image CD des Additions invité.

Dans Ubuntu, installer les outils nécessaires :

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL

sudo apt update sudo apt install build-essential dkms linux-headers-$(uname -r) -y

Après l'installation des Additions invité, redémarrer Ubuntu :

sudo reboot

Résultat attendu : Ctrl+C sous Windows puis Ctrl+Shift+V dans le terminal Ubuntu colle le texte. Dans les applications graphiques Ubuntu, Ctrl+V suffit généralement.

Erreur fréquente : l'option Bidirectionnel est activée mais rien ne se colle. Vérifier que les Additions invité sont installées pour le noyau courant, puis redémarrer la VM.

## 2. Vérifier Ubuntu et les ressources

But : confirmer l'architecture, la mémoire, l'espace disque et le réseau avant l'installation.

lsb\_release -a

uname -m

free -h

df -h /

ping -c 4 downloads.apache.org

Syntaxe : -c 4 demande exactement quatre paquets ICMP. La commande df -h affiche l'espace disque dans des unités lisibles.

Résultat attendu : uname -m affiche généralement x86\_64 ; la partition racine possède plusieurs gigaoctets libres ; le ping reçoit des réponses ou, au minimum, la résolution DNS fonctionne.

Erreur fréquente : « Temporary failure in name resolution ». Vérifier l'icône réseau de la VM et le mode NAT dans Configuration &gt; Réseau de VirtualBox.

## 3. Mettre Ubuntu à jour et installer les outils

But : obtenir les correctifs et les commandes utilisées par Hadoop.

sudo apt update

sudo apt upgrade -y

sudo apt install openjdk-17-jdk openssh-server rsync pdsh wget curl nano python3 libxml2-utils -y

Explication : openjdk-17-jdk fournit Java ; openssh-server permet aux scripts Hadoop de lancer les démons par SSH ; rsync copie efficacement les fichiers ; pdsh exécute une commande sur les nœuds ; wget et curl téléchargent ; nano édite ; xmllint vérifie les fichiers XML.

Résultat attendu : les paquets se terminent sans erreur et le service SSH devient disponible.

Erreur fréquente : dpkg a été interrompu. Exécuter sudo dpkg --configure -a, puis relancer sudo apt update.

## 4. Vérifier Java 17

But : Hadoop s'exécute dans la machine virtuelle Java.

java -version javac -version readlink -f $(which java)

Résultat attendu : une version OpenJDK 17 et un chemin proche de /usr/lib/jvm/java-17-openjdk-amd64/bin/java.

Important : JAVA\_HOME désigne le dossier du JDK, sans /bin/java. Sur une VM x86\_64 Ubuntu, la valeur utilisée ici est /usr/lib/jvm/java-17-openjdk-amd64.

## 5. Télécharger et vérifier Hadoop 3.5.0

But : récupérer l'archive binaire officielle et vérifier son intégrité.

cd ~/Downloads

wget [https://downloads.apache.org/hadoop/common/hadoop-3.5.0/hadoop-3.5.0.tar.gz](https://downloads.apache.org/hadoop/common/hadoop-3.5.0/hadoop-3.5.0.tar.gz)wget [https://downloads.apache.org/hadoop/common/hadoop-3.5.0/hadoop-3.5.0.tar.gz.sha512](https://downloads.apache.org/hadoop/common/hadoop-3.5.0/hadoop-3.5.0.tar.gz.sha512) sha512sum -c hadoop-3.5.0.tar.gz.sha512

Syntaxe : wget télécharge le fichier dans le dossier courant. sha512sum -c recalcule l'empreinte puis la compare à celle publiée par Apache.

Résultat attendu : hadoop-3.5.0.tar.gz: OK.

Erreur fréquente : « 404 Not Found ». Copier exactement l'adresse officielle, y compris common/hadoop-3.5.0. Si le téléchargement a été interrompu, utiliser wget -c suivi de la même URL pour reprendre.

## 6. Extraire Hadoop dans /opt/hadoop

But : installer Hadoop dans un chemin stable partagé par la configuration.

sudo tar -xzf ~/Downloads/hadoop-3.5.0.tar.gz -C /opt

sudo mv /opt/hadoop-3.5.0 /opt/hadoop

sudo chown -R "$USER":"$USER" /opt/hadoop

ls -la /opt/hadoop

Syntaxe : tar -xzf extrait une archive gzip ; -C /opt choisit la destination. chown attribue les fichiers à l'utilisateur courant.

Résultat attendu : /opt/hadoop contient bin, sbin, etc, lib et share.

Erreur fréquente : « Permission denied ». Vérifier que les opérations dans /opt sont lancées avec sudo et que chown a été exécuté.

## 7. Définir les variables d'environnement

But : rendre les commandes Hadoop disponibles dans chaque nouveau terminal.

Ouvrir le fichier personnel :

nano ~/.bashrc

Ajouter à la fin :

export JAVA\_HOME=/usr/lib/jvm/java-17-openjdk-amd64

export HADOOP\_HOME=/opt/hadoop

export HADOOP\_CONF\_DIR=$HADOOP\_HOME/etc/hadoop

export HADOOP\_COMMON\_HOME=$HADOOP\_HOME

export HADOOP\_HDFS\_HOME=$HADOOP\_HOME

export HADOOP\_MAPRED\_HOME=$HADOOP\_HOME

export YARN\_HOME=$HADOOP\_HOME

export PDSH\_RCMD\_TYPE=ssh

export PATH=$PATH:$HADOOP\_HOME/bin:$HADOOP\_HOME/sbin

Dans nano : Ctrl+O enregistre, Entrée confirme le nom, Ctrl+X quitte. Charger immédiatement les

nouvelles valeurs :

source ~/.bashrc

echo $JAVA\_HOME

echo $HADOOP\_HOME

hadoop version

Résultat attendu : les deux chemins s'affichent et hadoop version indique Hadoop 3.5.0.

Erreur fréquente : saisir export JAVA\_HOME=... dans un fichier inexistant ou tenter de l'exécuter comme un chemin. export est une commande du shell ; elle doit être tapée dans le terminal ou ajoutée à ~/.bashrc.

## 8. Indiquer JAVA\_HOME à Hadoop

But : garantir que les scripts Hadoop trouvent Java même lorsqu'ils sont lancés par SSH.

nano $HADOOP\_HOME/etc/hadoop/hadoop-env.sh

Rechercher une ligne JAVA\_HOME et ajouter ou corriger :

export JAVA\_HOME=/usr/lib/jvm/java-17-openjdk-amd64

grep JAVA\_HOME $HADOOP\_HOME/etc/hadoop/hadoop-env.sh

Résultat attendu : une ligne active export JAVA\_HOME=... apparaît. Une ligne commençant par # est un commentaire et n'est pas exécutée.

## 9. Configurer SSH sans mot de passe vers localhost

But : les scripts start-dfs.sh et start-yarn.sh se connectent au nœud déclaré dans workers.

sudo systemctl enable --now ssh

mkdir -p ~/.ssh

chmod 700 ~/.ssh

ssh-keygen -t ed25519 -N "" -f ~/.ssh/id\_ed25519

cat ~/.ssh/id\_ed25519.pub &gt;&gt; ~/.ssh/authorized\_keys

chmod 600 ~/.ssh/authorized\_keys

ssh localhost

Lors de la première connexion, répondre yes à la question sur l'empreinte. Aucun mot de passe ne doit ensuite être demandé. Quitter la session SSH :

exit

Explication : la clé privée reste dans id\_ed25519 ; la clé publique peut être ajoutée à authorized\_keys. Les permissions 700 et 600 empêchent SSH de refuser des fichiers trop ouverts.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL

Erreur fréquente : « id\_ed25519.pub: No such file or directory ». La paire de clés n'a pas encore été créée ; exécuter ssh-keygen avant cat. Si la clé existe déjà, ne pas l'écraser sans raison.

## 10. Créer les dossiers de données locaux

But : séparer les métadonnées du NameNode et les blocs du DataNode.

mkdir -p ~/hadoop\_data/hdfs/namenode

mkdir -p ~/hadoop\_data/hdfs/datanode

mkdir -p ~/hadoop\_tmp

ls -ld ~/hadoop\_data/hdfs/namenode ~/hadoop\_data/hdfs/datanode ~/hadoop\_tmp

Résultat attendu : les trois dossiers appartiennent à l'utilisateur courant.

## 11. Configurer core-site.xml

But : définir l'adresse logique du système de fichiers HDFS et le dossier temporaire.

nano $HADOOP\_HOME/etc/hadoop/core-site.xml

Remplacer le contenu par :

fs.defaultFShdfs://localhost:9000

hadoop.tmp.dir/home/VOTRE\_UTILISATEUR/hadoop\_tmp

Remplacer VOTRE\_UTILISATEUR par le résultat de whoami. Exemple : /home/etudiant/hadoop\_tmp.

fs.defaultFS indique que les commandes HDFS utiliseront le NameNode local sur le port RPC 9000.

## 12. Configurer hdfs-site.xml

But : fixer les dossiers du NameNode et du DataNode ainsi que la réplication à 1.

nano $HADOOP\_HOME/etc/hadoop/hdfs-site.xml

Contenu :

dfs.replication1

dfs.namenode.name.dirfile:/home/VOTRE\_UTILISATEUR/hadoop\_data/hdfs/namenode

dfs.datanode.data.dirfile:/home/VOTRE\_UTILISATEUR/hadoop\_data/hdfs/datanode

Pourquoi 1 ? Une seule machine ne peut pas héberger trois copies indépendantes. Dans un vrai cluster, le facteur 3 est fréquent mais reste configurable.

## 13. Configurer mapred-site.xml

But : demander à MapReduce d'utiliser YARN pour obtenir ses ressources.

Si le fichier n'existe pas, le créer à partir du modèle :

cp $HADOOP\_HOME/etc/hadoop/mapred-site.xml.template

$HADOOP\_HOME/etc/hadoop/mapred-site.xml 2&gt;/dev/null || true

nano $HADOOP\_HOME/etc/hadoop/mapred-site.xml

Contenu :

mapreduce.framework.nameyarn

mapreduce.application.classpath$HADOOP\_MAPRED\_HOME/share/hadoop/mapreduce/*:$HADOOP\_MAPRED\_HOME/share/hadoop/ma preduce/lib/*

Le symbole || true évite que l'absence du modèle bloque la suite : Hadoop 3.5.0 peut déjà fournir le fichier cible.

## 14. Configurer yarn-site.xml

But : activer le service de shuffle nécessaire aux tâches Reduce et transmettre les variables utiles

aux conteneurs.

nano $HADOOP\_HOME/etc/hadoop/yarn-site.xml

Contenu :

yarn.nodemanager.aux-servicesmapreduce\_shuffle

yarn.nodemanager.env-whitelistJAVA\_HOME,HADOOP\_COMMON\_HOME,HADOOP\_HDFS\_HOME,HADOOP\_CONF\_DIR,CLASSPATH\_PREPEND\_ DISTCACHE,HADOOP\_YARN\_HOME,HADOOP\_HOME,PATH,LANG,TZ,HADOOP\_MAPRED\_HOME

## 15. Déclarer le nœud de travail

But : indiquer aux scripts quels hôtes doivent lancer DataNode et NodeManager.

printf "localhost\n" &gt; $HADOOP\_HOME/etc/hadoop/workers cat $HADOOP\_HOME/etc/hadoop/workers

Résultat attendu : une seule ligne, localhost.

## 16. Vérifier la syntaxe XML

But : détecter une balise oubliée avant le démarrage.

for f in core-site.xml hdfs-site.xml mapred-site.xml yarn-site.xml; do xmllint --noout "$HADOOP\_HOME/etc/hadoop/$f" &amp;&amp; echo "$f : OK"; done

Résultat attendu : les quatre fichiers affichent OK.

Erreur fréquente : « Opening and ending tag mismatch ». Vérifier chaque paire ... et l'unique bloc ....

## 17. Formater le NameNode - une seule fois

But : initialiser le namespace HDFS et lui attribuer un identifiant de cluster.

hdfs namenode -format

Résultat attendu : le journal se termine par une indication de formatage réussi du dossier NameNode.

Attention : ne pas reformater à chaque démarrage. Un nouveau formatage crée un nouvel identifiant et peut rendre les blocs existants incompatibles avec le DataNode. En TP, reformater seulement lors de la première installation ou d'une remise à zéro volontaire.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL

## 18. Démarrer HDFS et YARN

But : lancer les cinq démons du cluster pédagogique.

start-dfs.sh

start-yarn.sh

jps

Résultat attendu : jps affiche NameNode, DataNode, SecondaryNameNode, ResourceManager, NodeManager et Jps. L'ordre peut varier.

Si un démon manque, consulter les journaux :

ls -lt $HADOOP\_HOME/logs | head

tail -n 60 $HADOOP\_HOME/logs/*namenode*.logtail -n 60 $HADOOP\_HOME/logs/*nodemanager*.log

## 19. Ouvrir les interfaces web

But : vérifier visuellement l'état de HDFS et de YARN.

Dans le navigateur Ubuntu :

http://localhost:9870

http://localhost:8088

9870 affiche l'interface du NameNode. Vérifier Live Nodes = 1. 8088 affiche le ResourceManager et les applications YARN.

Pour ouvrir depuis Windows, obtenir l'adresse de la VM avec hostname -I, utiliser http://ADRESSE\_VM:9870 et http://ADRESSE\_VM:8088, et vérifier le mode réseau ainsi que le pare-feu.

Erreur fréquente : la page ne répond pas. Vérifier jps, puis ss -ltn | grep -E '9870|8088'. Une interface absente signifie généralement que le démon correspondant n'a pas démarré.

## 20. Arrêter proprement et éteindre la VM

But : libérer la mémoire et éviter d'interrompre brutalement les démons.

stop-yarn.sh

stop-dfs.sh

jps

Après l'arrêt, jps ne doit plus montrer les cinq démons Hadoop. Vous pouvez ensuite éteindre Ubuntu avec le menu système ou :

sudo poweroff

Au prochain cours, démarrer la VM, ouvrir un terminal, puis exécuter start-dfs.sh, start-yarn.sh et jps. Il ne faut pas reformater le NameNode.

## 21. Dépannage rapide

## wget affiche 404 Not Found

La version ou le chemin de l'URL est incorrect. Utiliser l'adresse downloads.apache.org/hadoop/common/hadoop-3.5.0/ et vérifier les tirets.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL

## JAVA\_HOME: No such file or directory

Vérifier readlink -f $(which java). JAVA\_HOME doit pointer vers le dossier du JDK. Recharger ~/.bashrc avec source ~/.bashrc et corriger aussi hadoop-env.sh.

## authorized\_keys ne peut pas être créé

Exécuter mkdir -p ~/.ssh, ssh-keygen, puis cat ~/.ssh/id\_ed25519.pub &gt;&gt; ~/.ssh/authorized\_keys. Vérifier les permissions 700 et 600.

## ssh localhost demande encore un mot de passe

Vérifier systemctl status ssh, la présence de la clé publique dans authorized\_keys et les permissions. Tester ssh -v localhost pour voir l'étape refusée.

## NameNode apparaît mais pas DataNode

Lire le journal DataNode. Après un reformatage accidentel, l'identifiant de cluster peut différer. Seulement si les données du TP peuvent être supprimées : arrêter Hadoop, vider ~/hadoop\_data/hdfs/datanode/* puis redémarrer.

## ResourceManager apparaît mais pas NodeManager

Vérifier yarn-site.xml, JAVA\_HOME et les logs nodemanager. Une balise XML incorrecte ou une mémoire VM insuffisante est fréquente.

## start-dfs.sh utilise rsh ou refuse la connexion

Vérifier export PDSH\_RCMD\_TYPE=ssh dans ~/.bashrc, recharger le fichier et retester ssh localhost sans mot de passe.

## Checklist finale

- java -version affiche OpenJDK 17.
- hadoop version affiche Hadoop 3.5.0.
- ssh localhost fonctionne sans mot de passe.
- Les quatre fichiers XML passent xmllint.
- jps affiche les cinq démons Hadoop.
- http://localhost:9870 affiche un DataNode vivant.
- http://localhost:8088 affiche le ResourceManager.
- stop-yarn.sh et stop-dfs.sh arrêtent proprement les services.

## Travail à rendre

Un court compte rendu avec : la sortie de java -version, hadoop version et jps ; une capture authentique des interfaces 9870 et 8088 ; les quatre fichiers XML ; et la description d'une erreur rencontrée avec sa solution. Les captures doivent provenir de la machine de l'étudiant.

## Références

Documentation officielle Apache Hadoop 3.5.0 : Single Node Setup, HDFS Architecture et YARN Architecture. Les commandes de ce guide ciblent Ubuntu x86\_64 et Hadoop 3.5.0 ; adapter JAVA\_HOME si l'architecture ou la distribution diffère.