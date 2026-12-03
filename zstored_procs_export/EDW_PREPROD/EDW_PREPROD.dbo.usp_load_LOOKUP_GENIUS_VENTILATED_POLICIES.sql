-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_VENTILATED_POLICIES


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_VENTILATED_POLICIES
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_VENTILATED_POLICIES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_VENTILATED_POLICIES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**      2022-06-13  ststeedman         SD-194184 Add Ventilated Policy (OpenBox)
	**      2022-11-21  Tom Pickrell       Add select distinct to genius insert to eliminate duplicates
	**      2024-05-17  romcgonigle        SD-217994 Add Stacked Policy (Websure) And Genius Policy (OpenBox)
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

        TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES];
        INSERT  INTO [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES]
                ( [PolicyNumber] ,
                  [ProductCode] ,
                  [SectionDetailCode] ,
                  [VentilatedPolicy]
                )
                SELECT  DISTINCT CONVERT(VARCHAR(50), LTRIM(RTRIM(MAPORF))) COLLATE Latin1_General_CI_AI PolicyNumber ,
                        MAMAPC ProductCode ,
                        LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE))
                        + LTRIM(RTRIM(zuco.CORKRS)) + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI SectionDetailCode ,
                        CONVERT(VARCHAR(50), LTRIM(RTRIM(LEFT(NRNRNR,
                                                              CHARINDEX('|',
                                                              NRNRNR) - 1)))) COLLATE Latin1_General_CI_AI VentilatedPolicy
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                        INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
                WHERE   1 = 1
                        AND SKRECD = 'LIA'
                        AND ( zuco.COCTCO = 'PREM' )
                        AND NRNRNR LIKE '%|%';

		/*Gather info for etl_controller*/	
        SET @vn_rows_processed = ROWCOUNT_BIG()

        ------------------------------------------------------------------------
        -- OpenBox (Stacked over policy)
        ------------------------------------------------------------------------
        -- 2022-06-13 ststeedman SD-194184 Add Ventilated Policy (OpenBox)
        ------------------------------------------------------------------------
        INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES]
        (
            PolicyNumber,
            ProductCode,
            SectionDetailCode,
            VentilatedPolicy
        )
        ------------------------------------------------------------------------
        SELECT
            --------------------------------------------------------------------
            CAST(pol.sPolicyReference AS VARCHAR(50)) AS PolicyNumber,
            CAST('' AS VARCHAR(20)) AS ProductCode, -- NOT NULL
            CAST(NULL AS VARCHAR(20)) AS SectionDetailCode,
            -- lkp.T2Code AS ProductCode,
            -- ps.sSectionReference AS SectionDetailCode,
            CAST(ven.sPolicyReference AS VARCHAR(50)) AS VentilatedPolicy
        ------------------------------------------------------------------------
        FROM SRC_LLOYDS_DB.dbo.[Policy] AS pol
            --------------------------------------------------------------------
            JOIN SRC_LLOYDS_DB.dbo.[Policy] AS ven
                ON ven.lPolicyKey = pol.lStackedOverPolicyKey;
        ------------------------------------------------------------------------
        -- JOIN SRC_LLOYDS_DB.dbo.PolicyActivity AS pa
        --     ON pol.lActivePolicyActivityKey = pa.lPolicyActivityKey
        -- ---------------------------------------------------------------------
        -- JOIN SRC_LLOYDS_DB.dbo.PolicySection AS ps
        --     ON pa.lPolicyActivityKey = ps.lPolicyActivityKey
        -- ---------------------------------------------------------------------
        -- JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX AS lkp
        --     ON lkp.PolicyNumber = pol.sPolicyReference COLLATE Latin1_General_CI_AI;
        ------------------------------------------------------------------------

        ------------------------------------------------------------------------
        -- OpenBox (Other system ref)
        -- 2024-05-17 romcgonigle SD-217994 ETL Changes - Stacked Policies
        ------------------------------------------------------------------------
        INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES]
        (
            PolicyNumber,
            ProductCode,
            SectionDetailCode,
            VentilatedPolicy
        )
        SELECT
            CAST(pol.sPolicyReference AS VARCHAR(50)) AS PolicyNumber,
            CAST('' AS VARCHAR(20)) AS ProductCode, -- NOT NULL
            CAST(NULL AS VARCHAR(20)) AS SectionDetailCode,
            CAST(pol.sGeniusReference AS VARCHAR(50)) AS VentilatedPolicy
        FROM SRC_LLOYDS_DB.dbo.[Policy] AS pol
		WHERE pol.sGeniusReference IS NOT NULL
        ------------------------------------------------------------------------

        ------------------------------------------------------------------------
        -- Websure
        -- 2024-05-17 romcgonigle SD-217994 ETL Changes - Stacked Policies
        ------------------------------------------------------------------------
        INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES]
        (
            PolicyNumber,
            ProductCode,
            SectionDetailCode,
            VentilatedPolicy
        )
		SELECT CONVERT(VARCHAR(100), ISNULL(NULLIF(LTRIM(RTRIM(SUBSTRING(wpolicy.CertificateNumber,1,15))), ''), '-9999') + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))) AS PolicyNumber
		, CAST('' AS VARCHAR(20)) AS ProductCode
		, CAST(NULL AS VARCHAR(20)) AS SectionDetailCode
		, ext.ExtraInfo50 AS VentilatedPolicy
		FROM aw_stg.websure.qryEDW_Policy wpolicy
		JOIN aw_stg.websure.tblExtraInfo ext
		ON ext.RecordID = wpolicy.PolicyCode
		AND ext.TabName = 'Liability'
		AND ext.FormName = 'Policy'
		AND NULLIF(ExtraInfo50, '') IS NOT NULL
		WHERE 1 = 1
		AND wpolicy.SchemeCode IN (612, 672, 692)
		AND wpolicy.CoverFrom >= '2017-12-16'
        -- delete rows where policynumber and VentilatedPolicy are the same
        delete   FROM [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES]
        where PolicyNumber = VentilatedPolicy

        -- delete rows for policies that sart with SC, they have no bound premium
        delete   FROM [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES]
        where VentilatedPolicy in ('C013739/005','C022916/001','C013739/009')

        delete   FROM [EDW_PREPROD].[dbo].[LOOKUP_VENTILATED_POLICIES]
        where policynumber in ('SC012864/014A','SC058295/004A')

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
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

