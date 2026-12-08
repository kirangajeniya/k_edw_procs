USE SSISDB
GO

DECLARE @FolderName SYSNAME = '#SSISDB_FOLDERNAME#';

IF NOT EXISTS (SELECT 1
                           FROM SSISDB.catalog.folders
                           WHERE name = @FolderName)
BEGIN
       EXEC catalog.create_folder @folder_name = @FolderName
END
