-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Att_Cov_Drw



CREATE PROCEDURE [SSIS].[usp_DRW_Att_Cov_Drw]
AS 

	/*****************************************************************************
	**		Name:	SRC_DRW_DB.SSIS.usp_DRW_Att_Cov_Drw


			* Purpose:	
			--This is a script to insert the Darwin data for coverage into the nightly build of the EDW  
			--It is to be rebuilt every night


			10/22/08	Chris McLean
			12/28/12	rmm					proc template
			01/30/13	tap					performance tune
			02/13/13	tap					remove stat creation

			11/03/2015	Edwin I.			Removed Merge function and Modified Script with Delete & Insert
			02/08/2021  SM  https://alliedworld.atlassian.net/browse/EDW2-347
	**
	******************************************************************************/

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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			--delete all data from ATT_COV_EDW except for edw2 sources

			DELETE EDW_PREPROD.dbo.ATT_COV_EDW 
			--WHERE BE_ID NOT LIKE 'P%' AND BE_ID NOT LIKE 'D%' 
				WHERE BE_ID  LIKE  'L%'
			--INSERT INTO  EDW_PREPROD.dbo.ATT_COV_EDW
			--   (
			--	   BE_ID
			--	   ,START_DATE
			--	   ,END_DATE
			--	   ,BE_NAME
			--	   ,COV_CD
			--	   ,MSTR_PLCY_CD
			--	   ,COV_ENDRSMT_NUM
			--	   ,COV_TYPE
			--	   ,COV_CAT
			--	   ,COV_START_DT
			--	   ,COV_END_DT
			--	   ,COV_LIMIT_AMT
			--	   ,COV_DED1
			--	   ,COV_DED2
			--	   ,COV_PREM
			--	   ,COV_ORIG_CURR
			--	   ,DED1_CURR
			--	   ,DED2_CURR
			--	   ,COV_LIMIT_USD
			--	   ,COV_DED1_USD
			--	   ,COV_DED2_USD
			--	   ,COV_PREM_USD
			--	   ,COV_PREM_RT
			--	   ,COV_EXCH_RT
			--	   ,COV_RTNG_BASIS_AMT
			--	   ,COV_FLG_1
			--	   ,COV_FLG_2
			--	   ,COV_FLG_3
			--	   ,COV_NBR_1
			--	   ,COV_EXT_CD_1
			--	   ,COV_EXT_CD_2
			--	   ,COV_EXT_DT_1
			--	   ,COV_EXT_DT_2
			--	   ,COV_EXT_DT_3
			--	   ,COV_EXT_DT_4
			--	   ,COV_EXT_NBR_1
			--	   ,COV_EXT_NBR_2
			--	   ,COV_EXT_NBR_3
			--	   ,COV_EXT_NBR_4
			--	   ,COV_EXT_NBR_5
			--	   ,COV_EXT_NBR_6
			--	   ,COV_EXT_REF_1
			--	   ,COV_EXT_REF_2
			--	   ,COV_NARTVE
			--	   ,NJ_SURPLUS
			--	   ,AUDITABLE
			--	   ,ADMITTED
			--	   ,EXEMPT
			--	   ,SUBPROD_COMMISSION_PCT
			--)
			--SELECT BE_ID , 
			--       START_DATE, 
			--       END_DATE, 
			--       BE_NAME, 
			--       COV_CD, 
			--       MSTR_PLCY_CD, 
			--       COV_ENDRSMT_NUM, 
			--       COV_TYPE, 
			--       COV_CAT, 
			--       COV_START_DT, 
			--       COV_END_DT, 
			--       COV_LIMIT_AMT, 
			--       COV_DED1, 
			--       COV_DED2, 
			--       COV_PREM, 
			--       COV_ORIG_CURR, 
			--       DED1_CURR, 
			--       DED2_CURR, 
			--       COV_LIMIT_USD, 
			--       COV_DED1_USD, 
			--       COV_DED2_USD, 
			--       COV_PREM_USD, 
			--       COV_PREM_RT, 
			--       COV_EXCH_RT, 
			--       COV_RTNG_BASIS_AMT, 
			--       COV_FLG_1, 
			--       COV_FLG_2, 
			--       COV_FLG_3, 
			--       COV_NBR_1, 
			--       COV_EXT_CD_1, 
			--       COV_EXT_CD_2, 
			--       COV_EXT_DT_1, 
			--       COV_EXT_DT_2, 
			--       COV_EXT_DT_3, 
			--       COV_EXT_DT_4, 
			--       COV_EXT_NBR_1, 
			--       COV_EXT_NBR_2, 
			--       COV_EXT_NBR_3, 
			--       COV_EXT_NBR_4, 
			--       COV_EXT_NBR_5, 
			--       COV_EXT_NBR_6, 
			--       COV_EXT_REF_1, 
			--       COV_EXT_REF_2, 
			--       COV_NARTVE, 
			--       NJ_SURPLUS, 
			--       AUDITABLE, 
			--       ADMITTED, 
			--       EXEMPT, 
			--       SUBPROD_COMMISSION_PCT
			--FROM  EDW_PREPROD.dbo.ATT_COV
			--WHERE  END_date = '12/31/9999';

        --INSERT  INTO EDW_PREPROD.dbo.ATT_COV_EDW
        --        ( BE_ID ,
        --          START_DATE ,
        --          END_DATE ,
        --          BE_NAME ,
        --          COV_CD ,
        --          MSTR_PLCY_CD ,
        --          COV_ENDRSMT_NUM ,
        --          COV_TYPE ,
        --          COV_CAT ,
        --          COV_DED1 ,
        --          COV_PREM ,
        --          DED1_CURR ,
        --          COV_DED1_USD ,
        --          COV_EXCH_RT ,
        --          COV_FLG_1 ,
        --          COV_FLG_3 ,
        --          COV_EXT_CD_1 ,
        --          COV_EXT_CD_2 ,
        --          NJ_SURPLUS ,
        --          AUDITABLE ,
        --          ADMITTED ,
        --          EXEMPT ,
        --          SUBPROD_COMMISSION_PCT ,
        --          COV_START_DT ,
        --          COV_END_DT ,
        --          COV_LIMIT_AMT ,
        --          COV_FLG_2 ,
        --          COV_NBR_1 ,
        --          COV_EXT_DT_1 ,
        --          COV_EXT_DT_2 ,
        --          COV_EXT_DT_3 ,
        --          COV_EXT_DT_4 ,
        --          COV_EXT_NBR_2 ,
        --          COV_EXT_NBR_3 ,
        --          COV_EXT_NBR_5 ,
        --          COV_EXT_NBR_6 ,
        --          COV_EXT_REF_2 ,
        --          COV_NARTVE ,
        --          COV_ORIG_CURR ,
        --          COV_RTNG_BASIS_AMT ,
        --          COV_EXT_NBR_4 ,
        --          COV_EXT_REF_1 ,
        --          COV_DED2 ,
        --          DED2_CURR ,
        --          COV_PREM_USD ,
        --          COV_PREM_RT ,
        --          COV_EXT_NBR_1 ,
        --          COV_LIMIT_USD ,
        --          COV_DED2_USD
        --        )
        --        SELECT  PolicyCode + 'DC' + RIGHT(CoverageCode, 1) AS BE_ID ,
        --                [START_DATE] = '1753-01-01 00:00:00.000' ,
        --                [END_DATE] = '9999-12-31 00:00:00.000' ,
        --                CoverageName ,
        --                PolicyCode + 'DC' + RIGHT(CoverageCode, 1) ,
        --                PolicyCode + 'DC' + RIGHT(CoverageCode, 1) AS MSTR_PLCY_CD ,
        --                RIGHT(CoverageCode, 3) AS CoverageEndorsementNumber ,
        --                CoverageType ,
        --                CoverageCategory ,
        --                Deductible1 ,
        --                Premium ,
        --                Deductible1Currency ,
        --                Deductible1USD ,
        --                ExchangeRate ,
        --                COV_FLG_1 ,
        --                COV_FLG_3 ,
        --                COV_EXT_CD_1 ,
        --                COV_EXT_CD_2 ,
        --                NJ_SURPLUS ,
        --                AUDITABLE ,
        --                ADMITTED ,
        --                EXEMPT ,
        --                SUB_PROD_COMM_PCT ,
        --                CoverageEndorsementStartDate ,
        --                CoverageEndorsementEndDate ,
        --                LimitAmount ,
        --                COV_FLG_2 ,
        --                COV_NBR_1 ,
        --                COV_EXT_DT_1 ,
        --                COV_EXT_DT_2 ,
        --                COV_EXT_DT_3 ,
        --                COV_EXT_DT_4 ,
        --                COV_EXT_NBR_2 ,
        --                COV_EXT_NBR_3 ,
        --                COV_EXT_NBR_5 ,
        --                COV_EXT_NBR_6 ,
        --                COV_EXT_REF_2 ,
        --                COV_NARTVE ,
        --                CoverageOrigCurrency ,
        --                RatingBasisAmount ,
        --                COV_EXT_NBR_4 ,
        --                COV_EXT_REF_1 ,
        --                Deductible2 ,
        --                Deductible2Currency ,
        --                PremiumUSD ,
        --                PremiumRate ,
        --                COV_EXT_NBR_1 ,
        --                LimitAmountUSD ,
        --                Deductible2USD
        --        FROM    EDW_Staging.dbo.STG_CBE_Coverage_SPECIAL;

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM  etl.dbo.DAY WHERE  today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

