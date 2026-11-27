## TP 01 — Analyse de journaux web NASA avec Hadoop

## Stockage HDFS, traitement MapReduce WordCount et supervision YARN

## Année universitaire : 2026–2027 · Durée indicative : 3 heures Module : Big Data et bases de données NoSQL Enseignant : Pr AISSA Mohamed Khalil Établissement : ISMAGI

## Objectifs du TP

À la fin de ce TP, l’étudiant doit être capable de télécharger et examiner un jeu de données réel, distinguer le système de fichiers local de HDFS, charger un fichier volumineux dans HDFS, interpréter ses blocs, exécuter WordCount avec MapReduce, suivre l’application avec YARN et lire les résultats produits. Les sorties de terminal présentées dans ce document sont illustratives. Les identifiants, tailles exactes,

dates, numéros de processus et durées peuvent varier selon la machine.

## Prérequis

• Ubuntu fonctionne dans VirtualBox et dispose d’une connexion Internet. • Hadoop, HDFS, YARN et MapReduce sont déjà installés et configurés en mode pseudo-distribué. • Les commandes start-dfs.sh, start-yarn.sh, hdfs, yarn et hadoop sont disponibles. • Prévoir au moins 600 Mo d’espace libre pour le fichier compressé, sa version décompressée et sa copie dans HDFS. Attention : ne pas exécuter hdfs namenode -format. Le NameNode a déjà été initialisé pendant

l’installation.

## 1. Comprendre le scénario global

Le TP reproduit une chaîne Big Data simple avec un jeu de données réel :

Fichier NASA sur Internet → fichier local Ubuntu → stockage dans HDFS → WordCount MapReduce → exécution gérée par YARN → résultat dans HDFS → copie du résultat vers

Ubuntu

HDFS assure le stockage. MapReduce effectue le calcul. YARN attribue les ressources et suit l’exécution. Le programme WordCount lit le fichier dans HDFS, transforme les éléments séparés par des espaces en

paires clé-valeur, regroupe les clés identiques, additionne les valeurs puis écrit le résultat dans HDFS.

## Rôle des composants

• NameNode : conserve les métadonnées HDFS, notamment les noms, chemins et emplacements des blocs. • DataNode : stocke réellement les blocs de données. • ResourceManager : reçoit les applications YARN et attribue les ressources disponibles. • NodeManager : exécute les conteneurs sur le nœud.

• MapReduce : applique les phases Map, Shuffle/Sort et Reduce.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


- WordCount : exemple MapReduce qui compte les occurrences de chaque élément textuel séparé par des espaces.

## 2. Présentation du jeu de données NASA

Le fichier utilisé contient les requêtes reçues par le serveur web du Kennedy Space Center de la NASA pendant juillet 1995. Il est distribué sous forme gzip. Le téléchargement représente environ 20,7 Mo et le fichier décompressé environ 205 Mo.

Source : https://ita.ee.lbl.gov/html/contrib/NASA-HTTP.html

Téléchargement direct : https://ita.ee.lbl.gov/traces/NASA_access_log_Jul95.gz

## Structure d’une ligne

199.72.81.55 - - [01/Jul/1995:00:00:01 -0400] "GET /history/apollo/ HTTP/1.0" 200 6245

Extrait illustratif conforme au format du jeu de données.

• 199.72.81.55 : machine cliente ou adresse IP.

- [01/Jul/1995:00:00:01 -0400] : date, heure et fuseau.

• GET : méthode HTTP.

• /history/apollo/ : ressource demandée.

• HTTP/1.0 : version du protocole.

• 200 : code de réponse HTTP.

• 6245 : quantité de données envoyée pour cette réponse.

## 3. Préparer le dossier local

But : créer dans Ubuntu un espace réservé au TP.

mkdir -p ~/tp_nasa

mkdir signifie « make directory » et crée un dossier. L’option -p crée aussi les dossiers parents manquants et n’affiche pas d’erreur si le dossier existe déjà. Le symbole ~ représente le dossier personnel de l’utilisateur.

cd ~/tp_nasa

cd signifie « change directory » et place le terminal dans le dossier du TP.

pwd

pwd affiche le chemin absolu du dossier courant.

Résultat attendu : un chemin proche de /home/votre_utilisateur/tp_nasa.

df -h /

df affiche l’espace des systèmes de fichiers. L’option -h convertit les octets en unités lisibles comme Mo ou Go. Le caractère / désigne la partition racine.

Vérification : la colonne Avail doit indiquer plusieurs centaines de mégaoctets disponibles, de préférence au moins 1 Go.

## 4. Télécharger le fichier NASA

But : récupérer le fichier compressé depuis Internet.

wget https://ita.ee.lbl.gov/traces/NASA_access_log_Jul95.gz

wget télécharge la ressource indiquée par l’URL et l’enregistre dans le dossier courant. Aucune option supplémentaire n’est utilisée ici.


## Comprendre la sortie de wget

Resolving ita.ee.lbl.gov...

Le nom du serveur est traduit en adresse IP par le DNS.

Connecting to ita.ee.lbl.gov...

Ubuntu établit la connexion avec le serveur.

HTTP request sent, awaiting response... 200 OK

Le serveur a reçu la requête et le code HTTP 200 indique que le fichier est disponible.

Saving to: ‘NASA_access_log_Jul95.gz’

wget écrit les données dans ce fichier local.

ls -lh

ls affiche le contenu du dossier. L’option -l utilise le format détaillé : permissions, propriétaire, taille, date et nom. L’option -h affiche une taille lisible.

Résultat attendu : NASA_access_log_Jul95.gz apparaît avec une taille proche de 21 Mo.

## Reprendre un téléchargement interrompu

wget -c https://ita.ee.lbl.gov/traces/NASA_access_log_Jul95.gz

L’option -c signifie « continue ». Elle demande à wget de reprendre un fichier partiellement téléchargé au lieu de recommencer depuis le début.

## 5. Décompresser et observer les données

But : obtenir le fichier texte qui sera traité par Hadoop.

gunzip NASA_access_log_Jul95.gz

gunzip décompresse une archive gzip. Par défaut, le fichier .gz est remplacé par le fichier décompressé NASA_access_log_Jul95.

ls -lh NASA_access_log_Jul95

Cette commande demande les informations détaillées d’un fichier précis. L’option -h rend sa taille lisible.

## Résultat attendu : une taille proche de 205 Mo.

wc -l NASA_access_log_Jul95

wc effectue des comptages. L’option -l compte les lignes. Dans ce jeu de données, chaque ligne correspond à une requête HTTP.

head -n 5 NASA_access_log_Jul95

head affiche le début d’un fichier. L’option -n 5 limite l’affichage aux cinq premières lignes.

Observation 1 — Relever le nombre de lignes obtenu. Pourquoi peut-on considérer chaque ligne comme un événement ?

Observation 2 — Identifier dans une ligne l’hôte, la date, la méthode, l’URL, le code HTTP et le nombre d’octets.

## 6. Démarrer et vérifier Hadoop

But : rendre HDFS et YARN disponibles avant de charger ou traiter les données.

start-dfs.sh

Ce script démarre les services HDFS déclarés dans la configuration : NameNode, DataNode et SecondaryNameNode.

start-yarn.sh

Ce script démarre ResourceManager et NodeManager.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


jps

jps signifie « Java Process Status ». Il affiche les processus Java de l’utilisateur avec leur identifiant PID et leur nom.

1523 NameNode

1682 DataNode

1810 SecondaryNameNode

2011 ResourceManager

2140 NodeManager

2254 Jps

Sortie illustrative : les PID et l’ordre changent à chaque démarrage.

Résultat attendu : NameNode, DataNode, SecondaryNameNode, ResourceManager, NodeManager et Jps apparaissent.

hdfs dfsadmin -report

dfsadmin exécute une opération d’administration HDFS. L’option -report affiche la capacité, l’espace utilisé, le nombre de DataNodes vivants et les informations de chaque DataNode.

yarn node -list

yarn appelle l’outil YARN. La sous-commande node concerne les nœuds et l’option -list affiche les NodeManagers enregistrés.

Résultat attendu : un DataNode vivant dans le rapport HDFS et un NodeManager dans l’état RUNNING.

Si un service manque dans jps, ne poursuivre qu’après avoir vérifié les journaux Hadoop dans \$HADOOP_HOME/logs.

## 7. Créer l’arborescence dans HDFS

But : préparer dans HDFS le dossier qui recevra les données d’entrée.

hdfs dfs -mkdir -p /user/\$USER/tp_nasa/input

## Décomposition de la commande

• hdfs : lance les outils du système de fichiers distribué.

• dfs : sélectionne les commandes de manipulation de fichiers.

• -mkdir : crée un dossier dans HDFS.

• -p : crée les dossiers parents manquants et accepte un dossier déjà présent.

• \$USER : variable du shell remplacée par le nom de l’utilisateur connecté.

• /user/\$USER/tp_nasa/input : chemin HDFS, différent de /home/\$USER/tp_nasa dans Ubuntu.

hdfs dfs -ls -h /user/\$USER/tp_nasa

-ls liste le contenu HDFS. L’option -h rend les tailles lisibles.

Résultat attendu : le dossier input apparaît. Un dossier HDFS n’est pas visible avec la commande Linux ls.

## 8. Charger le fichier local dans HDFS

But : copier le fichier d’Ubuntu vers le système de fichiers distribué.

hdfs dfs -put NASA_access_log_Jul95 /user/\$USER/tp_nasa/input/

-put copie un fichier depuis le système local vers HDFS. Le premier argument est la source locale ; le deuxième est la destination HDFS. Le fichier local n’est pas déplacé ni supprimé.

hdfs dfs -ls -h /user/\$USER/tp_nasa/input

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


La sortie indique les permissions, le facteur de réplication du fichier, le propriétaire, le groupe, la taille, la date et le chemin HDFS.

hdfs dfs -du -h /user/\$USER/tp_nasa/input/NASA_access_log_Jul95

- du affiche trois informations : taille logique du fichier, espace consommé par toutes les répliques et chemin. L’option -h utilise des unités lisibles. Avec une réplication égale à 1, les deux tailles sont généralement identiques.

Observation 3 — Comparer la taille affichée par ls -lh dans Ubuntu et celle affichée par hdfs dfs -ls -h. Pourquoi le fichier existe-t-il maintenant dans deux systèmes de fichiers ?

## 9. Examiner les blocs HDFS

But : observer comment HDFS représente le fichier volumineux.

hdfs fsck /user/\$USER/tp_nasa/input/NASA_access_log_Jul95 -files -blocks -locations

## Options utilisées

- fsck : vérifie la cohérence d’un chemin HDFS.

- -files : affiche les fichiers rencontrés.

- -blocks : affiche les blocs de chaque fichier.

- -locations : affiche les DataNodes qui possèdent chaque bloc.

## Interpréter la sortie

- Total size : taille totale des données examinées.

- Total files : nombre de fichiers examinés.

- Total blocks : nombre de blocs validés.

- Default replication factor : nombre de copies demandé par la configuration.

- Average block replication : nombre moyen de copies réellement présentes.

- HEALTHY : les blocs nécessaires sont présents et le fichier est accessible.

Avec un fichier d’environ 205 Mo et des blocs de 128 Mo, HDFS utilise normalement deux blocs. Le résultat exact dépend de la configuration. Sur le cluster pédagogique à un seul DataNode, la réplication est normalement fixée à 1.

Observation 4 — Relever le nombre de blocs, leur taille et leur emplacement. Expliquer pourquoi tous les blocs sont sur le même DataNode.

## 10. Préparer l’exécution de WordCount

Hadoop refuse d’écrire dans un répertoire de sortie qui existe déjà. Nous supprimons uniquement l’ancien résultat éventuel avant chaque nouvelle exécution.

hdfs dfs -rm -r -f /user/\$USER/tp_nasa/output_wordcount

## Options utilisées

- -rm : supprime un fichier ou un dossier HDFS.

- -r : réalise la suppression récursive d’un dossier et de son contenu.

- -f : n’affiche pas d’erreur si le chemin n’existe pas.

Vérifier soigneusement le chemin avant une commande -rm -r. Ici, seule l’ancienne sortie du TP est ciblée.

Vérifier ensuite le fichier JAR qui contient les exemples MapReduce :

ls \$HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


\$HADOOP_HOME contient le chemin d’installation de Hadoop. Le caractère * est un joker remplacé par la version présente dans le nom du fichier.

## Résultat attendu : un chemin similaire à

/home/vboxuser/hadoop/share/hadoop/mapreduce/hadoop-mapreduce-examples-3.5.0.jar ou /opt/hadoop/share/hadoop/mapreduce/hadoop-mapreduce-examples-3.5.0.jar.

Le nom correct contient examples, avec la lettre a. Écrire exemples empêche le joker de trouver le fichier.

## 11. Exécuter MapReduce WordCount

But : compter toutes les chaînes séparées par des espaces dans les journaux NASA.

time hadoop jar \$HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar wordcount /user/\$USER/tp_nasa/input /user/\$USER/tp_nasa/output_wordcount

## Décomposition de la commande

- time : mesure le temps réel, le temps processeur utilisateur et le temps processeur système.

- hadoop jar : exécute une application Java empaquetée dans un fichier JAR.

- hadoop-mapreduce-examples-*.jar : JAR fourni avec Hadoop ; * représente le numéro de version.

- wordcount : nom du programme exemple à lancer.

- /user/\$USER/tp_nasa/input : dossier HDFS contenant les données d’entrée.

- /user/\$USER/tp_nasa/output_wordcount : nouveau dossier HDFS dans lequel le résultat sera écrit.

## Ce que fait WordCount

Map — Pour chaque élément lu, le Mapper produit une paire (élément, 1). Par exemple, le token GET produit (GET, 1).

Shuffle et Sort — Hadoop regroupe toutes les valeurs associées à la même clé : GET → [1, 1, 1, …].

Reduce — Le Reducer additionne les valeurs et écrit GET suivi du nombre total d’occurrences.

Ligne du journal → tokens → paires (token, 1) → regroupement par token → somme →

fichier résultat

## 12. Comprendre la sortie du job

## Identifiant de l’application

Submitted application application_...

YARN attribue un identifiant unique à l’application. Cet identifiant permet de la retrouver dans l’interface du ResourceManager et dans les journaux.

## Progression

map 0% reduce 0% map 100% reduce 0% map 100% reduce 100%

Map 100 % signifie que toutes les données d’entrée ont été lues et transformées. Reduce 100 % signifie

que les regroupements et les sommes sont terminés.

## Compteurs essentiels

- Map input records : nombre de lignes lues dans les fichiers d’entrée.

- Map output records : nombre total de paires intermédiaires émises par les Mappers.

- Reduce input groups : nombre de clés distinctes reçues par le Reducer.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


- Reduce output records : nombre de lignes écrites dans le résultat.

- HDFS bytes read : quantité de données lue depuis HDFS.

- HDFS bytes written : quantité de données écrite dans HDFS.

## Mesures de time

real 1m...

user

sys 0m...

- real : durée totale observée entre le lancement et la fin.

- user : temps CPU utilisé par le programme en mode utilisateur sur la machine qui lance la commande.

- sys : temps CPU utilisé par le noyau Linux.

La durée dépend des ressources de la VM, de la taille des blocs et de la charge du système.

0m...

## 13. Suivre l’application dans YARN

Pendant l’exécution, ouvrir un deuxième terminal et saisir :

yarn application -list

application sélectionne la gestion des applications ; -list affiche les applications actuellement actives.

Après la fin du traitement :

yarn application -list -appStates ALL

- appStates filtre selon les états. La valeur ALL demande les applications actives et terminées, notamment RUNNING, FINISHED, FAILED ou KILLED.

Ouvrir également dans le navigateur Ubuntu :

http://localhost:8088

8088 est le port web du ResourceManager. L’interface présente l’identifiant, le nom, l’utilisateur, l’état, la progression et la durée des applications.

Résultat attendu : l’application WordCount termine dans l’état FINISHED avec un état final SUCCEEDED.

## 14. Examiner les fichiers de résultat

hdfs dfs -ls -h /user/\$USER/tp_nasa/output_wordcount

La commande liste les fichiers produits par MapReduce.

## Fichiers normalement présents

- _SUCCESS : fichier vide indiquant que le job s’est terminé correctement.

- part-r-00000 : première partie produite par un Reducer. La lettre r signifie reduce.

## Afficher un aperçu du résultat :

hdfs dfs -cat /user/\$USER/tp_nasa/output_wordcount/part-r-* | head -n 20

- cat envoie le contenu HDFS vers la sortie du terminal. Le joker * sélectionne toutes les parties. Le symbole | transmet cette sortie à head, qui conserve les vingt premières lignes.

Afficher les trente éléments les plus fréquents :

hdfs dfs -cat /user/\$USER/tp_nasa/output_wordcount/part-r-* | sort -k2 -nr | head -n 30

## Options de tri

- | : tube Linux ; il envoie la sortie d’une commande vers l’entrée de la suivante.

• sort : trie les lignes reçues.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


- -k2 : utilise la deuxième colonne, c’est-à-dire le compteur.

- -n : compare les valeurs comme des nombres.

- -r : inverse l’ordre pour commencer par les valeurs les plus grandes.

- head -n 30 : conserve les trente premières lignes.

Ce tri est exécuté par Linux sur la sortie reçue. Il ne lance pas un deuxième job MapReduce.

## 15. Interpréter le résultat réel

WordCount découpe uniquement selon les espaces. Il ne connaît pas la structure d’un journal HTTP. Il peut donc compter : des adresses IP, des dates, des méthodes HTTP, des URL, des codes, des tailles et des fragments contenant encore des guillemets ou de la ponctuation.

Par exemple, le token peut apparaître sous la forme "GET avec le guillemet d’ouverture, et HTTP/1.0" avec le guillemet de fermeture. Les formes GET et "GET seraient considérées comme deux clés différentes.

Le nombre associé au token 200 n’est pas nécessairement un comptage parfaitement fiable des réponses HTTP 200 : la valeur 200 pourrait aussi apparaître dans un autre champ. Une analyse précise doit parser les colonnes du journal.

Observation 5 — Relever les dix éléments les plus fréquents et proposer une interprétation pour chacun.

Observation 6 — Expliquer pourquoi WordCount constitue une première analyse générale, mais pas encore une analyse métier correcte des codes HTTP.

Observation 7 — Quel traitement personnalisé faudrait-il écrire pour compter uniquement les codes HTTP 200, 302, 404 et 500 ?

## 16. Télécharger le résultat vers Ubuntu

But : copier le résultat HDFS vers le système de fichiers local.

hdfs dfs -get /user/\$USER/tp_nasa/output_wordcount/part-r-00000

~/tp_nasa/resultat_wordcount.txt

- get copie un fichier de HDFS vers Ubuntu. Le premier argument est la source HDFS ; le deuxième est le chemin local de destination.

ls -lh ~/tp_nasa/resultat_wordcount.txt

Cette commande confirme que le fichier local existe et affiche sa taille.

wc -l ~/tp_nasa/resultat_wordcount.txt

Le nombre de lignes correspond normalement au nombre de clés distinctes écrites par le Reducer.

head -n 20 ~/tp_nasa/resultat_wordcount.txt

Cette commande affiche les vingt premières lignes de la copie locale.

Observation 8 — Comparer Reduce output records avec le nombre obtenu par wc -l. Les deux valeurs sont-elles cohérentes ?

## 17. Arrêter proprement les services

Lorsque le TP est terminé et que la machine virtuelle doit être arrêtée :

stop-yarn.sh

Le script arrête ResourceManager et NodeManager.

stop-dfs.sh

Le script arrête NameNode, DataNode et SecondaryNameNode.

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


jps

Après l’arrêt, les cinq démons Hadoop ne doivent plus apparaître. Jps apparaît parce qu’il s’agit de la commande en cours.

Ne pas supprimer les données du TP si elles seront utilisées dans la séance suivante.

## 18. Dépannage

## JAR does not exist or is not a normal file

Le shell n’a trouvé aucun fichier correspondant au chemin. Vérifier HADOOP_HOME, la présence du JAR et l’orthographe anglaise examples.

echo \$HADOOP_HOME

ls \$HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar

## File already exists: output_wordcount

Le dossier de sortie existe déjà. Hadoop évite de l’écraser. Supprimer seulement l’ancienne sortie, puis relancer le job.

hdfs dfs -rm -r -f /user/\$USER/tp_nasa/output_wordcount

## Input path does not exist

Le chemin d’entrée HDFS est absent ou mal écrit. Vérifier l’arborescence :

hdfs dfs -ls -h /user/\$USER/tp_nasa/input

## Connection refused ou aucun DataNode

Vérifier les services, puis redémarrer ceux qui manquent :

jps

start-dfs.sh

start-yarn.sh

## Le téléchargement est incomplet

Relancer wget avec -c, puis vérifier la taille du fichier avant gunzip.

wget -c https://ita.ee.lbl.gov/traces/NASA_access_log_Jul95.gz

## 19. Questions de synthèse

- 1. Quelle différence existe entre le fichier local ~/tp_nasa/NASA_access_log_Jul95 et le fichier HDFS /user/\$USER/tp_nasa/input/NASA_access_log_Jul95 ?

- 2. Quel composant conserve les métadonnées et quel composant conserve les blocs ?

- 3. Pourquoi HDFS divise-t-il un fichier volumineux en blocs ?

- 4. Quel est le rôle de YARN pendant l’exécution de WordCount ?

- 5. Que produit le Mapper pour chaque token ?

- 6. Que se passe-t-il pendant Shuffle et Sort ?

- 7. Que calcule le Reducer ?

- 8. Pourquoi le dossier de sortie doit-il être absent avant le lancement ?

- 9. Quelle différence existe entre -put et -get ?

- 10. Pourquoi l’analyse des codes HTTP exige-t-elle un programme plus précis que WordCount ?

Pr AISSA Mohamed Khalil · ISMAGI · Big Data et bases de données NoSQL


## Checklist finale

- Le fichier NASA a été téléchargé et décompressé.

- wc -l et head ont permis d’examiner les données locales.

- jps affiche les services HDFS et YARN pendant le traitement.

- Le fichier NASA est présent dans /user/\$USER/tp_nasa/input.

- hdfs fsck indique que le fichier est HEALTHY.

- WordCount termine avec map 100% reduce 100%.

- L’application apparaît dans YARN avec un état final réussi.

- _SUCCESS et part-r-00000 sont présents dans le dossier de sortie.

- Les éléments les plus fréquents ont été affichés et interprétés.

- Le résultat a été copié de HDFS vers Ubuntu.

## À retenir

Dans ce TP, HDFS n’a pas compté les mots : il a stocké les données d’entrée et le résultat. MapReduce a réalisé le comptage. YARN a géré l’exécution et les ressources. L’ensemble forme une première chaîne de traitement Big Data complète sur un cluster pseudo-distribué.

## Références

NASA HTTP Logs : https://ita.ee.lbl.gov/html/contrib/NASA-HTTP.html

Apache Hadoop 3.5.0 — File System Shell :

https://hadoop.apache.org/docs/r3.5.0/hadoop-project-dist/hadoop-common/FileSystemShell.html

Apache Hadoop 3.5.0 — MapReduce Tutorial :

https://hadoop.apache.org/docs/current/hadoop-mapreduce-client/hadoop-mapreduce-client-core/MapRed uceTutorial.html

Apache Hadoop — YARN Commands :

https://hadoop.apache.org/docs/current/hadoop-yarn/hadoop-yarn-site/YarnCommands.html
