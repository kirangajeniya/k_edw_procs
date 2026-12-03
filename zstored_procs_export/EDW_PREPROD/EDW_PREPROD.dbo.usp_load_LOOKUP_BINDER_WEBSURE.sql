-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_BINDER_WEBSURE


--SELECT * FROM EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE;

CREATE PROCEDURE dbo.usp_load_LOOKUP_BINDER_WEBSURE
AS

	/**********************************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_BINDER_WEBSURE
	**		Desc:	This proc truncates and loads EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE.
	**
	**		Date:	        Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		08/09/2020	Colin Daley		   WEB-310: Changing the filter on EPI (level1.ExtraNumeric1) so that it is on Masters
        **              2024-02-01      Brent Dej          SD-270955 Include new Scheme 692 (GM Commericial UKC)
	**
        **
	**********************************************************************************************************************/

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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE;
            
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE
        SELECT --level1.RecordID,
                ( LTRIM(RTRIM(( CAST(ISNULL(( NULLIF(pol.CertificateNumber,
                                                      '') ), '-9999') AS VARCHAR(15))
                                + '/'
                                + CAST(ISNULL(pol.PolicyCode, '-9999') AS VARCHAR(10)) ))) ) AS PolicyNumber
              --, level1.TabName, level1.FormName
              --, level1.ExtraInfo1 AS PolicyType
                ,
                CAST(lkpPT.Name AS VARCHAR(50)) AS PolicyType ,
                ISNULL(level1.ExtraInfo3, 'N/A') AS MasterPolicy ,
                --, level1.ExtraInfo2 AS Frequency                
                CAST(YEAR(pol.CoverFrom) AS VARCHAR(4)) AS YOA ,
                CAST(lkpF.Name AS VARCHAR(50)) AS Frequency,
                CASE WHEN CAST(lkpPT.Name AS VARCHAR(50)) LIKE 'MASTER%' THEN CAST(level1.ExtraNumeric1 AS [DECIMAL](13, 2)) ELSE
                CAST(0.00 AS [DECIMAL](13, 2)) END AS MasterEPI --EstimatedPremiumIncome
                ,
                pol.OriginalCurrency AS EPI_CCY
                --, 0.0 AS GPI
        FROM    aw_stg.websure.qryEDW_Policy pol
                LEFT JOIN aw_stg.websure.tblExtraInfo level1 ON pol.PolicyCode = level1.RecordID
                LEFT JOIN aw_stg.websure.qryEDW_Lookup lkpPT ON level1.ExtraInfo1 = lkpPT.Code
                                                  AND lkpPT.ListID = 'PolicyType'
                LEFT JOIN aw_stg.websure.qryEDW_Lookup lkpF ON level1.ExtraInfo2 = lkpF.Code
                                                AND lkpF.ListID = 'BDXFREQ'
        WHERE   1 = 1
                AND pol.SchemeCode IN ( 612, 672, 692 )
                AND pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
              --AND level1.RecordID = 375313
              --AND level1.RecordID = 378433
                AND level1.TabName = 'Binding Authority'
				-- Exclude Masters with EPI = 0 (WEB-310)
                AND (
						(lkpPT.Name LIKE '%MASTER%' AND ISNULL(level1.ExtraNumeric1, 0) != 0) -- master EPI <> 0 
						OR lkpPT.Name LIKE '%DECLARATION%'
					)
				
				-- Delete Decs which are associated with Masters that have EPI = 0 (do not have an associated master in LOOKUP_BINDER_WEBSURE) (WEB-310)
				DELETE decs
				FROM EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE decs
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE masters ON decs.MasterPolicy = masters.PolicyNumber 
				WHERE masters.PolicyNumber IS NULL AND decs.PolicyType LIKE '%DECLARATION%'

				-- Delete Decs which are self-referencing (WEB-310)
				DELETE decs
				FROM EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE decs
				WHERE PolicyNumber = MasterPolicy AND PolicyType LIKE '%DECLARATION%'

                --Set all the 'declaration' policies to have the YOA of their 'master' policies.
                UPDATE g_dec
                SET g_dec.YOA = g_mas.YOA
                --SELECT g_mas.PolicyNumber, g_mas.PolicyType, g_mas.MasterPolicy, g_mas.YOA
                --, g_dec.PolicyNumber, g_dec.PolicyType, g_dec.MasterPolicy, g_dec.YOA
                FROM EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE g_mas
                JOIN EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE g_dec
                ON g_mas.PolicyNumber = g_dec.MasterPolicy
                --AND g_mas.PolicyNumber = 'C022736/004'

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

