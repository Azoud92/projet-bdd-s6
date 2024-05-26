# 🎬 Projet de Bases de Données 2024

## 📁 Création de la base de données

Afin de pouvoir effectuer la création de nos tables ainsi que l'import des CSV et les requêtes, il faut préalablement créer la base de données avec cette commande :

```sql
CREATE DATABASE cinenet;
```

Puis on s'y connecte :
```bash
\c cinenet
```

On peut ensuite initialiser nos tables (attention, si les tables étaient déjà initialisées, elles seront effacées et recréées) :
```bash
\i createTables.sql
```

On remplit nos tables avec nos CSV :
```bash
\i importCsv.sql
```

Enfin, on peut lancer notre script de requêtes (certaines sont intéractives et demanderont une entrée clavier) :
```bash
\i requests.sql
```

## 👥 Équipe projet

- **JOFFRIN Evan (22102052)**
- **EL JAMAI Ali (22104439)**