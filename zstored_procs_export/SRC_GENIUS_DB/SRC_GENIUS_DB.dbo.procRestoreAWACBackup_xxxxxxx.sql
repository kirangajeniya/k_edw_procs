-- Database: SRC_GENIUS_DB
-- Schema: dbo
-- Procedure: procRestoreAWACBackup_xxxxxxx

CREATE PROCEDURE [dbo].[procRestoreAWACBackup_xxxxxxx] 
	@dbfilepath varchar(800),
	@dbname varchar(200),
        @datafilename varchar(200),
        @logfilename varchar(200),
        @datafilepath varchar(800),
        @logfilepath varchar(800)
AS BEGIN
  DECLARE @vchrBackupPath varchar (800)
  SELECT @vchrBackupPath = @dbfilepath
  -- Restore from Backup
  RESTORE DATABASE @dbname
  FROM DISK = @vchrBackupPath
  WITH MOVE @datafilename TO @datafilepath,
  MOVE @logfilename TO @logfilepath,
 REPLACE   
END
