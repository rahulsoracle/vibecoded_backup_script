-- MySQLShell dump 2.0.1  Distrib Ver 9.5.0 for Linux on x86_64 - for MySQL 9.5.0 (MySQL Community Server (GPL)), for Linux (x86_64)
--
-- Host: 10.0.1.179    Database: salescode_db    Table: table_with_rowid2_staging
-- ------------------------------------------------------
-- Server version	9.5.0

--
-- Current Database: `salescode_db`
--

USE `salescode_db`;

--
-- Table structure for table `table_with_rowid2_staging`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE IF NOT EXISTS `table_with_rowid2_staging` (
  `rowid` int NOT NULL AUTO_INCREMENT,
  `colA` varchar(50) DEFAULT NULL,
  `colB` date DEFAULT NULL,
  PRIMARY KEY (`rowid`),
  UNIQUE KEY `rowid` (`rowid`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
