-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_Policy_DatesUpdate

-----------------------------------------------------------------------------------------------------------------------------------------------------------

CREATE PROCEDURE [dbo].[usp_Policy_DatesUpdate]
-- edw_staging.[dbo].[usp_Policy_DatesUpdate]
AS /*****************************************************************************
            **   Name:  [dbo].[usp_Policy_DatesUpdate]
            **   Desc:     updates table
            **   Tables:   EDW_STAGING.dbo.STG_CBE_POLICY
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **	  31-Jul-14		tq					Added Healthcare date fixes INC0142223
            **	  29-Aug-16		tq					Revised logic to catch and update all products
 ******************************************************************************/

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
                
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.';
                            
            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
        END;

    ELSE
        BEGIN


            BEGIN TRY 

                BEGIN TRANSACTION; 
                                


-- drop tables
                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_ZUM0ZUMZ' )
                    BEGIN
                        DROP TABLE ##TEMP_ZUM0ZUMZ;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_Coverage_3' )
                    BEGIN
                        DROP TABLE ##TEMP_Coverage_3;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateReceived' )
                    BEGIN
                        DROP TABLE ##TEMP_DateReceived;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_BoundDate' )
                    BEGIN
                        DROP TABLE ##TEMP_BoundDate;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateQuoted' )
                    BEGIN
                        DROP TABLE ##TEMP_DateQuoted;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_PendingLitDate' )
                    BEGIN
                        DROP TABLE ##TEMP_PendingLitDate;
                    END;

-- create tables
                DECLARE @Coverage_2 TABLE
                    (
                      [MasterNum] [CHAR](6) NOT NULL ,
                      [MasterSeq] [CHAR](3) NOT NULL ,
                      [SectionSeq] [CHAR](2) NOT NULL ,
                      [SectionDetailSeq] [CHAR](3) NULL ,
                      [CovSeq] [CHAR](3) NOT NULL ,
                      [CovType] [CHAR](4) NOT NULL ,
                      [Cov2_PK_ID] [INT] IDENTITY(1, 1)
                                         PRIMARY KEY
                    );
	
                INSERT  INTO @Coverage_2
                        ( [MasterNum] ,
                          [MasterSeq] ,
                          [SectionSeq] ,
                          [SectionDetailSeq] ,
                          [CovSeq] ,
                          [CovType] 
	                    )
                        SELECT DISTINCT
                                C.CEMANU AS MasterNum ,
                                C.CEMASE AS MasterSeq ,
                                C.CERKRS AS SectionSeq ,
                                SectionDetailSeq ,
                                C.CECVSQ AS CovSeq ,
                                C.CECTCO AS CovType
                        FROM    SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement C
                                INNER JOIN ( SELECT MIN(CESDSQ) AS SectionDetailSeq ,
                                                    CEMANU ,
                                                    CEMASE ,
                                                    CERKRS
                                             FROM   SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement
                                             GROUP BY CEMANU ,
                                                    CEMASE ,
                                                    CERKRS
                                           ) Ed ON C.CEMANU = Ed.CEMANU
                                                   AND C.CEMASE = Ed.CEMASE
                                                   AND C.CERKRS = Ed.CERKRS;

                SELECT     DISTINCT
                        ZUM0DF00.M0MANU AS MasterNum ,
                        ZUM0DF00.M0MASE AS MasterSeq ,
                        ZUM0DF00.M0RKRS AS SectionSeq ,
                        ZUM0DF00.M0SDSQ AS SectionDetailSeq ,
                        ZUM0DF00.M0CVSQ AS CovSeq ,
                        ZUMZDF00.MZEDD1 AS DateRecieved ,
                        ZUMZDF00.MZEDD2 AS BoundDate ,
                        ZUMZDF00.MZEDD3 AS DateQuoted ,
                        ZUMZDF00.MZEDD4 AS PendingLitDate
                INTO    ##TEMP_ZUM0ZUMZ
                FROM    SRC_GENIUS_DB.dbo.ZUM0DF00
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 ON ZUM0DF00.M0EDSG = ZUMZDF00.MZEDSG
                WHERE   ZUMZDF00.MZEDD1 + ZUMZDF00.MZEDD2 + ZUMZDF00.MZEDD3
                        + ZUMZDF00.MZEDD4 <> '0000';


                SELECT  C.MasterNum ,
                        C.MasterSeq ,
                        C.SectionSeq ,
                        C.SectionDetailSeq ,
                        C.CovSeq ,
                        C.CovType ,
                        Z.DateRecieved ,
                        Z.BoundDate ,
                        Z.DateQuoted ,
                        Z.PendingLitDate ,
                        C.MasterNum + C.SectionSeq AS MasterNum_MasterSeq
                INTO    ##TEMP_Coverage_3
                FROM    @Coverage_2 C
                        LEFT OUTER JOIN ##TEMP_ZUM0ZUMZ Z ON C.MasterNum = Z.MasterNum
                                                             AND C.MasterSeq = Z.MasterSeq
                                                             AND C.SectionSeq = Z.SectionSeq
                                                             AND C.SectionDetailSeq = Z.SectionDetailSeq
                                                             AND C.CovSeq = Z.CovSeq
                WHERE   C.CovType IN ( 'OCC', 'DATA' ) AND C.SectionDetailSeq = '001';
		

-- ##TEMP_DateReceived	
                SELECT DISTINCT
                        C.MasterNum + C.MasterSeq PolCode ,
                        C.DateRecieved
                INTO    ##TEMP_DateReceived
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.DateRecieved IS NOT NULL
                        AND LEN(C.DateRecieved) = 7; 

-- ##TEMP_BoundDate	
                SELECT DISTINCT
                        C.MasterNum + C.MasterSeq PolCode ,
                        C.BoundDate
                INTO    ##TEMP_BoundDate
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.BoundDate IS NOT NULL
                        AND LEN(C.BoundDate) = 7; 

-- ##TEMP_DateQuoted	
                SELECT DISTINCT
                        C.MasterNum + C.MasterSeq PolCode ,
                        C.DateQuoted
                INTO    ##TEMP_DateQuoted
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.DateQuoted IS NOT NULL
                        AND LEN(C.DateQuoted) = 7; 

-- ##TEMP_PendingLitDate	
                SELECT DISTINCT
                        C.MasterNum + C.MasterSeq PolCode ,
                        C.PendingLitDate
                INTO    ##TEMP_PendingLitDate
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.PendingLitDate IS NOT NULL
                        AND LEN(C.PendingLitDate) = 7; 

-----------------------------------------------------------------------------------------------------------------------------------------------------------
-- RUN UPDATES

                UPDATE  EDW_Staging.dbo.STG_CBE_Policy
                SET     DateRecieved = CASE WHEN C.DateRecieved = '0'
                                            THEN '1/1/1900'
                                            ELSE EDW_Staging.dbo.udfOconv(C.DateRecieved)
                                       END
                FROM    ##TEMP_DateReceived C
                WHERE   PolicyCode = C.PolCode; 


                UPDATE  EDW_Staging.dbo.STG_CBE_Policy
                SET     BoundDate = CASE WHEN C.BoundDate = '0'
                                         THEN '1/1/1900'
                                         ELSE EDW_Staging.dbo.udfOconv(C.BoundDate)
                                    END
                FROM    ##TEMP_BoundDate C
                WHERE   PolicyCode = C.PolCode; 

                UPDATE  EDW_Staging.dbo.STG_CBE_Policy
                SET     DateQuoted = CASE WHEN C.DateQuoted = '0'
                                          THEN '1/1/1900'
                                          ELSE EDW_Staging.dbo.udfOconv(C.DateQuoted)
                                     END
                FROM    ##TEMP_DateQuoted C
                WHERE   PolicyCode = C.PolCode; 

                UPDATE  EDW_Staging.dbo.STG_CBE_Policy
                SET     PendingLitDate = CASE WHEN C.PendingLitDate = '0'
                                              THEN '1/1/1900'
                                              ELSE EDW_Staging.dbo.udfOconv(C.PendingLitDate)
                                         END
                FROM    ##TEMP_PendingLitDate C
                WHERE   PolicyCode = C.PolCode; 

-- CLEANUP

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_ZUM0ZUMZ' )
                    BEGIN
                        DROP TABLE ##TEMP_ZUM0ZUMZ;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_Coverage_3' )
                    BEGIN
                        DROP TABLE ##TEMP_Coverage_3;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateReceived' )
                    BEGIN
                        DROP TABLE ##TEMP_DateReceived;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_BoundDate' )
                    BEGIN
                        DROP TABLE ##TEMP_BoundDate;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateQuoted' )
                    BEGIN
                        DROP TABLE ##TEMP_DateQuoted;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_PendingLitDate' )
                    BEGIN
                        DROP TABLE ##TEMP_PendingLitDate;
                    END;


                                                                                                
                                /*Gather info for etl_controller*/
                                                
                SET @vn_rows_processed = ROWCOUNT_BIG();
                SET @vn_last_processed_event_id = SCOPE_IDENTITY();
                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
                SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                  @vn_max_event_id);
			                                         
                SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                               FROM     ETL.dbo.day
                                               WHERE    today = 1
                                             );    

											/*Update etl_controller:*/
			                       
                EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error, @ps_comment = NULL,
                    @pn_max_processed_event_id = @vn_max_event_id;                                                                                     
                                                                                                
                COMMIT TRANSACTION; 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0
                    BEGIN
                        ROLLBACK TRANSACTION;
                    END;

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

                SET @vs_user_message = 'Error: Loading destination_table_name between '
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

                                /*Update etl_controller:*/

                EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id;
            
                                /*Log error in error_log table */

                EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team';

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

            END CATCH;     

        END;





