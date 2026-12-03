-- Database: SRC_LLOYDS_DB
-- Schema: dbo
-- Procedure: track_table_stats


--USE ETL
--USE AW_SRC
--USE AW_STG
--USE Accounting
--USE SRC_DRW_DB
--USE SRC_LLOYDS_DB
--USE SRC_SUN_DB
--USE SRC_TIRS_DB
--USE EDW_PREPROD
--USE EDW_Staging
--USE IBNR
--USE EARNINGS
--USE DASHBOARD
--USE SRC_SF

CREATE PROC dbo.track_table_stats
AS
BEGIN 

    DECLARE @id INT
    DECLARE @type CHARACTER(2)
    DECLARE @pages BIGINT
    DECLARE @dbname SYSNAME
    DECLARE @dbsize DEC(15, 0)
    DECLARE @bytesperpage DEC(15, 0)
    DECLARE @pagesperMB DEC(15, 0)
    DECLARE @low INT
   
    SET @dbname = DB_NAME()
   
    DECLARE @tmpTblSpace TABLE
        (
          objid BIGINT NULL ,
          rows BIGINT NULL ,
          reserved DEC(15) NULL ,
          data DEC(15) NULL ,
          indexp DEC(15) NULL ,
          unused DEC(15) NULL
        )
   
    SET NOCOUNT ON
   
   -- Create a cursor to loop through the user tables
    DECLARE c_tables CURSOR
    FOR
        SELECT  id
        FROM    sysobjects
        WHERE   xtype = 'U'
   
   -- NOW OPEN THE CURSOR, LOOP THROUGH THE TABLES AND INSERT INTO
   -- THE TEMPORARY TABLE VARIABLE.
    OPEN c_tables
    FETCH NEXT FROM c_tables
   INTO @id
    WHILE @@FETCH_STATUS = 0 
        BEGIN
       /* Code stolen from the sp_spaceused proc from MSSQL */
            INSERT  INTO @tmpTblSpace
                    ( objid ,
                      reserved
                    )
                    SELECT  objid = @id ,
                            SUM(reserved)
                    FROM    sysindexes
                    WHERE   indid IN ( 0, 1, 255 )
                            AND id = @id
       
            SELECT  @pages = SUM(dpages)
            FROM    sysindexes
            WHERE   indid < 2
                    AND id = @id
       
            SELECT  @pages = @pages + ISNULL(SUM(used), 0)
            FROM    sysindexes
            WHERE   indid = 255
                    AND id = @id
       
            UPDATE  @tmpTblSpace
            SET     data = @pages
            WHERE   objid = @id

       /* index: sum(used) where indid in (0, 1, 255) - data */
            UPDATE  @tmpTblSpace
            SET     indexp = ( SELECT   SUM(used)
                               FROM     sysindexes
                               WHERE    indid IN ( 0, 1, 255 )
                                        AND id = @id
                             ) - data
            WHERE   objid = @id
       
       /* unused: sum(reserved) - sum(used) where indid in (0, 1, 255) */
            UPDATE  @tmpTblSpace
            SET     unused = reserved - ( SELECT    SUM(used)
                                          FROM      sysindexes
                                          WHERE     indid IN ( 0, 1, 255 )
                                                    AND id = @id
                                        )
            WHERE   objid = @id
       
            UPDATE  @tmpTblSpace
            SET     rows = i.rows
            FROM    sysindexes i
            WHERE   i.indid < 2
                    AND i.id = @id
                    AND objid = @id
       
            FETCH NEXT FROM c_tables
       INTO @id
        END
   
   
    SELECT  @low = d.low
    FROM    master.dbo.spt_values d
    WHERE   d.NUMBER = 1
            AND d.TYPE = 'E'

    INSERT  INTO etl.audit.table_tracking
            ( database_name ,
              table_name ,
              row_count ,
              reserved_bytes ,
              data_bytes ,
              index_bytes ,
              unused_bytes ,
              insert_datetime ,
              insert_day_key
            )
            SELECT  @dbname AS database_name ,
                    so.name table_name ,
                    CONVERT(BIGINT, spc.rows) row_count ,
                    CONVERT(BIGINT, LTRIM(STR(spc.reserved * @low, 15, 0))) reserved_bytes ,
                    CONVERT(BIGINT, LTRIM(STR(spc.data * @low, 15, 0))) data_bytes ,
                    CONVERT(BIGINT, LTRIM(STR(spc.indexp * @low, 15, 0))) index_bytes ,
                    CONVERT(BIGINT, LTRIM(STR(spc.unused * @low, 15, 0))) unused_bytes ,
                    GETDATE() ,
                    etl.dbo.get_day_key(GETDATE())
            FROM    @tmpTblSpace spc
                    INNER JOIN sysobjects so ON spc.objid = so.id

   
   -- CLEANUP THE CURSOR
    CLOSE c_tables
    DEALLOCATE c_tables
END