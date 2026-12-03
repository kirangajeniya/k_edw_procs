-- Database: ETL
-- Schema: support
-- Procedure: audit_disk_space


CREATE PROC support.audit_disk_space 
    (
      @pb_full AS BIT ,
      @pb_check AS BIT  
    )
AS 
    BEGIN
	
        SET NOCOUNT ON 	

        IF EXISTS ( SELECT  name
                    FROM    tempdb..sysobjects
                    WHERE   name = '#tmp_DriveSpace' ) 
            DROP TABLE #tmp_DriveSpace

        IF EXISTS ( SELECT  name
                    FROM    tempdb..sysobjects
                    WHERE   name = '#tmp_DriveInfo' ) 
            DROP TABLE #tmp_DriveInfo

        DECLARE @Result INT
        DECLARE @objFSO INT
        DECLARE @Drv INT 
        DECLARE @cDrive VARCHAR(13) 
        DECLARE @Size VARCHAR(50)
        DECLARE @Free VARCHAR(50) 
        DECLARE @Label VARCHAR(10)

        CREATE TABLE #tmp_DriveSpace
            (
              DriveLetter CHAR(1) NOT NULL ,
              FreeSpace VARCHAR(10) NOT NULL
            )

        CREATE TABLE #tmp_DriveInfo
            (
              DriveLetter CHAR(1) ,
              TotalSpace BIGINT ,
              FreeSpace BIGINT ,
              Label VARCHAR(10)
            )


        CREATE TABLE #tmp_Report
            (
              driveLetter VARCHAR(5) ,
              Label VARCHAR(55) ,
              FreeSpaceGB INT ,
              UsedSpaceMB INT ,
              TotalSpaceMB INT ,
              PercentFree DECIMAL(15, 2)
            )


        INSERT  INTO #tmp_DriveSpace
                EXEC master.dbo.xp_fixeddrives


-- Iterate through drive letters.
        DECLARE curDriveLetters CURSOR
        FOR
            SELECT  driveletter
            FROM    #tmp_DriveSpace

        DECLARE @DriveLetter CHAR(1)
        OPEN curDriveLetters

        FETCH NEXT FROM curDriveLetters INTO @DriveLetter
        WHILE ( @@fetch_status <> -1 ) 
            BEGIN
                IF ( @@fetch_status <> -2 ) 
                    BEGIN

                        SET @cDrive = 'GetDrive("' + @DriveLetter + '")' 

                        EXEC @Result = sp_OACreate 'Scripting.FileSystemObject',
                            @objFSO OUTPUT 

                        IF @Result = 0 
                            EXEC @Result = sp_OAMethod @objFSO, @cDrive,
                                @Drv OUTPUT 

                        IF @Result = 0 
                            EXEC @Result = sp_OAGetProperty @Drv, 'TotalSize',
                                @Size OUTPUT 

                        IF @Result = 0 
                            EXEC @Result = sp_OAGetProperty @Drv, 'FreeSpace',
                                @Free OUTPUT 

                        IF @Result = 0 
                            EXEC @Result = sp_OAGetProperty @Drv, 'VolumeName',
                                @Label OUTPUT 

                        IF @Result <> 0 
                            EXEC sp_OADestroy @Drv 
                        EXEC sp_OADestroy @objFSO 

                        SET @Size = ( CONVERT(BIGINT, @Size) / 1048576 )

                        SET @Free = ( CONVERT(BIGINT, @Free) / 1048576 )
			

                        INSERT  INTO #tmp_DriveInfo
                        VALUES  ( @DriveLetter, @Size, @Free, @Label )

                    END
                FETCH NEXT FROM curDriveLetters INTO @DriveLetter
            END

        CLOSE curDriveLetters
        DEALLOCATE curDriveLetters

        IF ( @pb_check = 1 ) 
            BEGIN
                SELECT  1 AS alert
                            FROM    ( SELECT    * ,
                                                ( FreeSpace * 1.00 )
                                                / ( TotalSpace * 1.00 ) * 100 AS percentage_free
                                      FROM      #tmp_DriveInfo
                                    ) AS a
                            WHERE   percentage_free < 10 

            END

        IF ( @pb_full = 1 ) 
            BEGIN
                SELECT  *
                FROM    ( SELECT    * ,
                                    ( FreeSpace * 1.00 ) / ( TotalSpace * 1.00 )
                                    * 100 AS percentage_free
                          FROM      #tmp_DriveInfo
                        ) AS a
                WHERE   percentage_free < 10
            END


    END
