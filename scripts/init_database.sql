USE master;
GO


IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'DunnhumbyDataWarehouse')
BEGIN
    ALTER DATABASE DunnhumbyDataWarehouse SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DunnhumbyDataWarehouse;
END;
GO

CREATE DATABASE DunnhumbyDataWarehouse;
GO

USE DunnhumbyDataWarehouse;
GO

CREATE SCHEMA bronze;
GO
CREATE SCHEMA silver;
GO
CREATE SCHEMA gold;
GO