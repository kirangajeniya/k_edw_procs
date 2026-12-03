-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_INDUSTRY_CLASS


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_INDUSTRY_CLASS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_INDUSTRY_CLASS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_INDUSTRY_CLASS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_GENIUS_INDUSTRY_CLASS;
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_GENIUS_INDUSTRY_CLASS
                ( PolicyNumber ,
                  PolicyCode ,
                  SectionDetailCode ,
                  ProductCode ,
                  INDUSTRY_CLASS_CODE ,
                  INDUSTRY_CLASS_DESC
                )
                SELECT DISTINCT
                        CONVERT(VARCHAR(50), LTRIM(RTRIM(zuma.MAPORF))) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        LTRIM(RTRIM(SFMANU + SFMASE)) COLLATE Latin1_General_CI_AI PolicyCode ,
                        LTRIM(RTRIM(SFMANU + SFMASE + zusf.SFRKRS
                                    + zusf.SFSDSQ)) COLLATE Latin1_General_CI_AI SectionDetailCode ,
                        CONVERT(VARCHAR(50), MAMAPC) ProductCode ,
                        MYCO05 AS INDUSTRY_CLASS_CODE ,
                        CONVERT(VARCHAR(250), zhav.AVAVDS) COLLATE Latin1_General_CI_AI INDUSTRY_CLASS_DESC
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                              AND SKMASE = SFMASE
                                                              AND SKRKRS = SFRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                              AND SFMASE = zuco.COMASE
                                                              AND SFRKRS = CORKRS
                                                              AND SFSDSQ = COSDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.CORKRS = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value zhav ON zhav.AVAVCD = MYCO05
                                                              AND AVVLCD = 'IC'
                WHERE   1 = 1
                        AND MYEDDC = 'CASINF'
                        AND MAMAPC LIKE 'CASP%'
                        AND LTRIM(RTRIM(MYCO05)) <> ''
                UNION ALL
                SELECT DISTINCT
                        CONVERT(VARCHAR(50), LTRIM(RTRIM(zuma.MAPORF))) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        LTRIM(RTRIM(SFMANU + SFMASE)) COLLATE Latin1_General_CI_AI PolicyCode ,
                        LTRIM(RTRIM(SFMANU + SFMASE + zusf.SFRKRS
                                    + zusf.SFSDSQ)) COLLATE Latin1_General_CI_AI SectionDetailCode ,
                        CONVERT(VARCHAR(50), MAMAPC) ProductCode ,
                        MYCO01 AS INDUSTRY_CLASS_CODE ,
                        CONVERT(VARCHAR(250), UPPER(CVV235)) COLLATE Latin1_General_CI_AI INDUSTRY_CLASS_DESC
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                              AND SKMASE = SFMASE
                                                              AND SKRKRS = SFRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                              AND SFMASE = zuco.COMASE
                                                              AND SFRKRS = CORKRS
                                                              AND SFSDSQ = COSDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.CORKRS = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 zhcv ON zhcv.CVV243 = MYCO01
                                                              AND CVVG01 = 'IC'
                WHERE   1 = 1
                        AND MYEDDC = 'GBED1P'
                        AND MAMAPC LIKE 'CASG%'
                        AND LTRIM(RTRIM(MYCO01)) <> '';

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

