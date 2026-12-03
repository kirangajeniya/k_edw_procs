-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_LCODES

     -- EXEC usp_load_LOOKUP_LCODES
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_LCODES]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_LCODES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_LCODES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/15/2017	Chris O Toole		Initial Version
	**		24/11/2020	Chris O Toole		CB-2656 add GD8
	**		05/05/2022	Chris O Toole		SD-191059 add GD1 from Claims
	**		12/05/2022	Kevin Broderick	Deploy COT change as a hotfix
	**		23/05/2024	Colin Daley			Premium AU L10s added		
	******************************************************************************/

    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF

    DECLARE
        @vs_process_name VARCHAR(100) ,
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

       -- Backup 'L07', 'L08', 'L09', 'L10', 'GD1' to allow update using just latest 2 months from UW and Claims
       SELECT CODE_TYPE, LCODE, LCODE_CI_AS, LCODE_DESC
       INTO #LOOKUP_LCODES_TEMP
       FROM [EDW_PREPROD].[dbo].[LOOKUP_LCODES]
             WHERE [CODE_TYPE] IN ( 'L07', 'L08', 'L09', 'L10', 'GD1' );
       -- OK to TRUNC now

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LCODES

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LCODES
                ( CODE_TYPE ,
                  LCODE ,
                  LCODE_CI_AS ,
                  LCODE_DESC
                )
                SELECT DISTINCT 'L01' CODE_TYPE, [L1]       COLLATE DATABASE_DEFAULT AS LCODE, [L1]     COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS,[L1]        COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM [DM_DataStandard].DBO.[DirectL1Mapping]   WITH (NOLOCK)
                UNION
                SELECT DISTINCT 'L02' CODE_TYPE, [L2]       COLLATE DATABASE_DEFAULT AS LCODE, [L2]     COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L2_Name]  COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM [DM_DataStandard].[dbo].[DirectL2Mapping] WITH (NOLOCK)
                UNION
                SELECT DISTINCT 'L03' CODE_TYPE, [L3]       COLLATE DATABASE_DEFAULT AS LCODE, [L3]     COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L3_Name]  COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM [DM_DataStandard].[dbo].[DirectL3Mapping] WITH (NOLOCK)
                UNION
                SELECT DISTINCT 'L04' CODE_TYPE, [L4]       COLLATE DATABASE_DEFAULT as LCODE, [L4]     COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L4_Name]  COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM [DM_DataStandard].[dbo].[L4Mapping]       WITH (NOLOCK)
                UNION
                SELECT DISTINCT 'L05' CODE_TYPE, [L05]      COLLATE DATABASE_DEFAULT AS LCODE, [L05]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L05]      COLLATE DATABASE_DEFAULT AS LCODE_DESC from DM_DataStandard..DirectL5ClaimMapping     WITH (NOLOCK)
                WHERE [L05] IS NOT NULL
                UNION
                SELECT DISTINCT 'L06' CODE_TYPE, [L6]       COLLATE DATABASE_DEFAULT as LCODE, [L6]     COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L6_Name]  COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM [DM_DataStandard].[dbo].[DirectL6Mapping] WITH (NOLOCK)
                UNION
                SELECT  CODE_TYPE ,                                                     LCODE ,                                                 LCODE_CI_AS ,                                       LCODE_DESC FROM #LOOKUP_LCODES_TEMP                       WITH (NOLOCK)
                UNION 
				SELECT DISTINCT 'L10' CODE_TYPE, [L10]      COLLATE DATABASE_DEFAULT AS LCODE, [L10]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, L10      COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM  DM_DataStandard.premium.map_L10  WITH (NOLOCK)
				UNION
                SELECT DISTINCT 'L07' CODE_TYPE, [L07]      COLLATE DATABASE_DEFAULT AS LCODE, [L07]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS , [L07]     COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM edw_preprod.whsusr.RS_DIRECT_UNDERWRITING WITH (NOLOCK)
                WHERE accounting_period_date BETWEEN CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-2) ) AS datetime) AND CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-1) ) AS datetime) AND [L07] IS NOT NULL
                UNION
                SELECT DISTINCT 'L08' CODE_TYPE, [L08]      COLLATE DATABASE_DEFAULT AS LCODE, [L08]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L08]      COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM edw_preprod.whsusr.RS_DIRECT_UNDERWRITING WITH (NOLOCK)
                WHERE accounting_period_date BETWEEN CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-2) ) AS datetime) AND CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-1) ) AS datetime) AND [L08] IS NOT NULL
                UNION
                SELECT DISTINCT 'L09' CODE_TYPE, [L09]      COLLATE DATABASE_DEFAULT AS LCODE, [L09]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L09]      COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM edw_preprod.whsusr.RS_DIRECT_UNDERWRITING WITH (NOLOCK)
                WHERE accounting_period_date BETWEEN CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-2) ) AS datetime) AND CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-1) ) AS datetime) AND [L09] IS NOT NULL
                UNION
                SELECT DISTINCT 'L10' CODE_TYPE, [L10]      COLLATE DATABASE_DEFAULT AS LCODE, [L10]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [L10]      COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM edw_preprod.whsusr.RS_DIRECT_UNDERWRITING WITH (NOLOCK)
                WHERE accounting_period_date BETWEEN CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-2) ) AS datetime) AND CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-1) ) AS datetime) AND [L10] IS NOT NULL
				AND l10 NOT IN (SELECT l10 FROM  DM_DataStandard.premium.map_L10)
                UNION
                SELECT DISTINCT 'GD1' CODE_TYPE, [GD1]      COLLATE DATABASE_DEFAULT AS LCODE, [GD1]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [GD1]      COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM edw_preprod.whsusr.RS_DIRECT_UNDERWRITING WITH (NOLOCK)
                WHERE accounting_period_date BETWEEN CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-2) ) AS datetime) AND CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-1) ) AS datetime) AND [GD1] IS NOT NULL
                UNION
                SELECT DISTINCT 'GD1' CODE_TYPE, [GD1]      COLLATE DATABASE_DEFAULT AS LCODE, [GD1]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [GD1]      COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM edw_preprod.whsusr.RS_DIRECT_CLAIM        WITH (NOLOCK)
                WHERE accounting_period_date BETWEEN CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-2) ) AS datetime) AND CAST(DATEADD(dd,1,EOMONTH(CURRENT_TIMESTAMP,-1) ) AS datetime) AND [GD1] IS NOT NULL
                UNION
                SELECT DISTINCT 'MBU' CODE_TYPE, [MBU]      COLLATE DATABASE_DEFAULT AS LCODE, [MBU]    COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [MBU]      COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM DM_DataStandard..DirectL1Mapping          WITH (NOLOCK)
                WHERE [MBU] IS NOT NULL
                UNION                                       -- Begin CB-2656 add GD8
                SELECT DISTINCT 'GD8' CODE_TYPE, [GD8-SG]   COLLATE DATABASE_DEFAULT AS LCODE, [GD8-SG] COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [GD8-SG]   COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM DM_DataStandard.dbo.DirectGD8Mapping      WITH (NOLOCK)
                WHERE [GD8-SG] IS NOT NULL
                UNION
                SELECT DISTINCT 'GD8' CODE_TYPE, [GD8-HK]   COLLATE DATABASE_DEFAULT AS LCODE, [GD8-HK] COLLATE SQL_Latin1_General_CP1_CI_AS AS LCODE_CI_AS, [GD8-HK]   COLLATE DATABASE_DEFAULT AS LCODE_DESC FROM DM_DataStandard.dbo.DirectGD8Mapping      WITH (NOLOCK)
                WHERE [GD8-HK] IS NOT NULL					-- End CB-2656 add GD8


        DROP TABLE #LOOKUP_LCODES_TEMP;


		/***************** End LCODE Block *****************/

		/*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)

        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id

		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH


