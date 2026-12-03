-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Get_ATT_COV_EDW_Data


CREATE  PROCEDURE dbo.usp_Get_ATT_COV_EDW_Data
(
	@strSource Varchar(10)
)
AS
/*
*************************************************************************************************
* Database Name: SRC_PROCEDE_DB
* Procedure Name: DBO.usp_Get_ATT_COV_EDW_Data
* Description: Gets the Data Staging Source Table to load the table EDW_PREPROD.dbo.ATT_COV_EDW
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec dbo.usp_Get_ATT_COV_EDW_Data @strSource = 'ACTUAL'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 07/10/10	Vikram Bade			1.00			Initial Script
* 10/14/21	Tom Pickrell			2.00			Update to remove temp tables for ssis 2017
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/

	SET NOCOUNT ON
	SET ANSI_NULLS ON
	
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
		BEGIN
			If @strSource = 'DUMMY' 
			BEGIN
				Select DISTINCT
					BE_ID = Convert(Varchar(30),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001')
					,PLCY_CD = Convert(Varchar(20),'RI_' + replicate('0',6-len(ContractID)) + Convert(Varchar(50),ContractID) + '_' + Convert(Varchar(50),ContractLayerNumber)) 
					,[START_DATE]	= getDate()
					,[END_DATE]		= '9999-12-31 00:00:00.000'
					,BE_NAME = Convert(Varchar(255),convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001RI') -- AGL or OCC or PREM -- work here
					,COV_CD = Convert(Varchar(255),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001')
					,MSTR_PLCY_CD = Convert(Varchar(255),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001')
					,COV_ENDRSMT_NUM = Right(Convert(Varchar(255),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001'),3)
					,COV_TYPE = 'Reinsurance'
					,COV_CAT = 'INT'
					,COV_START_DT = ContractEffDate
					,COV_END_DT = ContractExpDate
					,COV_LIMIT_AMT =CoverageLimit
					,COV_DED1 = 0
					,COV_DED2 = 0
					,COV_PREM = 0
					,COV_ORIG_CURR = ContractBaseCurrency
					,DED1_CURR = ContractBaseCurrency
					,DED2_CURR = ContractBaseCurrency
					,COV_LIMIT_USD =  CoverageLimit *  
						Case
							When ContractBaseCurrency = 'USD' Then 1
							Else CurrencyExchangeRate
						End
					,COV_DED1_USD = 0
					,COV_DED2_USD = 0
					,COV_PREM_USD = 0
					,COV_PREM_RT = isNull(PremiumRatePercent,0)
					,COV_EXCH_RT = CurrencyExchangeRate
					,COV_RTNG_BASIS_AMT = 0
					,COV_FLG_1 = NULL
					,COV_FLG_2 = NULL
					,COV_FLG_3 = NULL
					,COV_NBR_1 = NULL
					,COV_EXT_CD_1 = 'Uncoded'
					,COV_EXT_CD_2 = 'Uncoded'
					,COV_EXT_DT_1 = '1900-01-01 00:00:00.000'
					,COV_EXT_DT_2 = '1900-01-01 00:00:00.000'
					,COV_EXT_DT_3 = '1900-01-01 00:00:00.000'
					,COV_EXT_DT_4 = '1900-01-01 00:00:00.000'
					,COV_EXT_NBR_1 = NULL
					,COV_EXT_NBR_2 = NULL
					,COV_EXT_NBR_3 = NULL
					,COV_EXT_NBR_4 = NULL
					,COV_EXT_NBR_5 = NULL
					,COV_EXT_NBR_6 = NULL
					,COV_EXT_REF_1 = NULL
					,COV_EXT_REF_2 = NULL
					,COV_NARTVE = NULL
					,NJ_SURPLUS = NULL
					,AUDITABLE = NULL
					,ADMITTED = NULL
					,EXEMPT = NULL
					,SUBPROD_COMMISSION_PCT = NULL
					From dbo.V_Procede_RI_Treaty_FULL Where 1 =  2
			END
			Else
			Begin
				
				TRUNCATE TABLE src_procede_db.dbo.get_att_cov_snapshot
				
				;With CTE as
				(
					Select
						ROW_NUMBER() OVER (PARTITION BY ContractID,ContractLayerNumber ORDER BY EndorsementChangeDate Desc) as RowNumb
						,*
						From dbo.V_Procede_RI_Treaty_FULL
						--Where TermTypeCode In ('CLAIM','PREMM')
				)



				INSERT INTO src_procede_db.dbo.get_att_cov_snapshot
				Select DISTINCT
					--BE_ID = Convert(Varchar(30),'RI_' + replicate('0',6-len(ContractID)) + Convert(Varchar(50),ContractID) + '_' + Convert(Varchar(50),ContractLayerNumber)) 
					BE_ID = Convert(Varchar(30),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001')
					,PLCY_CD = Convert(Varchar(30),'RI_' + replicate('0',6-len(ContractID)) + Convert(Varchar(50),ContractID) + '_' + Convert(Varchar(50),ContractLayerNumber)) 
					,[START_DATE]	= getDate()
					,[END_DATE]		= '9999-12-31 00:00:00.000'
					,BE_NAME = Convert(Varchar(255),convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001RI') -- AGL or OCC or PREM -- work here
					,COV_CD = Convert(Varchar(255),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001')
					,MSTR_PLCY_CD = Convert(Varchar(255),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001')
					,COV_ENDRSMT_NUM = Right(Convert(Varchar(255),'RI_' + convert(varchar(20),replicate('0',6-len(ContractID))+Convert(Varchar(50),ContractID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber) + '001001'),3)
					,COV_TYPE = 'Reinsurance'
					,COV_CAT = 'INT'
					,COV_START_DT = ContractEffDate
					,COV_END_DT = ContractExpDate
					,COV_LIMIT_AMT =CoverageLimit
					,COV_DED1 = 0
					,COV_DED2 = 0
					,COV_PREM = 0
					,COV_ORIG_CURR = ContractBaseCurrency
					,DED1_CURR = ContractBaseCurrency
					,DED2_CURR = ContractBaseCurrency
					,COV_LIMIT_USD =  CoverageLimit *  
						Case
							When ContractBaseCurrency = 'USD' Then 1
							Else CurrencyExchangeRate
						End
					,COV_DED1_USD = 0
					,COV_DED2_USD = 0
					,COV_PREM_USD = 0
					,COV_PREM_RT = isNull(PremiumRatePercent,0)
					,COV_EXCH_RT = CurrencyExchangeRate
					,COV_RTNG_BASIS_AMT = 0
					,COV_FLG_1 = NULL
					,COV_FLG_2 = NULL
					,COV_FLG_3 = NULL
					,COV_NBR_1 = NULL
					,COV_EXT_CD_1 = 'Uncoded'
					,COV_EXT_CD_2 = 'Uncoded'
					,COV_EXT_DT_1 = '1900-01-01 00:00:00.000'
					,COV_EXT_DT_2 = '1900-01-01 00:00:00.000'
					,COV_EXT_DT_3 = '1900-01-01 00:00:00.000'
					,COV_EXT_DT_4 = '1900-01-01 00:00:00.000'
					,COV_EXT_NBR_1 = NULL
					,COV_EXT_NBR_2 = NULL
					,COV_EXT_NBR_3 = NULL
					,COV_EXT_NBR_4 = NULL
					,COV_EXT_NBR_5 = NULL
					,COV_EXT_NBR_6 = NULL
					,COV_EXT_REF_1 = NULL
					,COV_EXT_REF_2 = NULL
					,COV_NARTVE = NULL
					,NJ_SURPLUS = NULL
					,AUDITABLE = NULL
					,ADMITTED = NULL
					,EXEMPT = NULL
					,SUBPROD_COMMISSION_PCT = NULL
					From CTE Where RowNumb = 1


				TRUNCATE TABLE src_procede_db.dbo.get_att_cov_CovLimitData
				TRUNCATE TABLE src_procede_db.dbo.get_att_cov_CovPremRtData 

				INSERT INTO src_procede_db.dbo.get_att_cov_CovLimitData 
				Select BE_ID,MAX(isNull(COV_LIMIT_AMT,0)) COV_LIMIT_AMT,MAX(isNull(COV_LIMIT_USD,0)) COV_LIMIT_USD 
				From src_procede_db.dbo.get_att_cov_snapshot Group by BE_ID
				INSERT INTO src_procede_db.dbo.get_att_cov_CovPremRtData 
				Select BE_ID,MAX(isNull(COV_PREM_RT,0)) COV_PREM_RT
				From src_procede_db.dbo.get_att_cov_snapshot Group by BE_ID


				Select DISTINCT
						T.BE_ID
						,T.PLCY_CD
						,[START_DATE]
						,[END_DATE]
						,BE_NAME
						,COV_CD
						,MSTR_PLCY_CD
						,COV_ENDRSMT_NUM
						,COV_TYPE
						,COV_CAT
						,COV_START_DT
						,COV_END_DT
						,CL.COV_LIMIT_AMT
						,COV_DED1
						,COV_DED2
						,COV_PREM
						,COV_ORIG_CURR
						,DED1_CURR
						,DED2_CURR
						,CL.COV_LIMIT_USD
						,COV_DED1_USD
						,COV_DED2_USD
						,COV_PREM_USD
						,CPR.COV_PREM_RT
						,COV_EXCH_RT
						,COV_RTNG_BASIS_AMT
						,COV_FLG_1
						,COV_FLG_2
						,COV_FLG_3
						,COV_NBR_1
						,COV_EXT_CD_1
						,COV_EXT_CD_2
						,COV_EXT_DT_1
						,COV_EXT_DT_2
						,COV_EXT_DT_3
						,COV_EXT_DT_4
						,COV_EXT_NBR_1
						,COV_EXT_NBR_2
						,COV_EXT_NBR_3
						,COV_EXT_NBR_4
						,COV_EXT_NBR_5
						,COV_EXT_NBR_6
						,COV_EXT_REF_1
						,COV_EXT_REF_2
						,COV_NARTVE
						,NJ_SURPLUS
						,AUDITABLE
						,ADMITTED
						,EXEMPT
						,SUBPROD_COMMISSION_PCT
					From src_procede_db.dbo.get_att_cov_snapshot T
						Left Outer Join src_procede_db.dbo.get_att_cov_CovLimitData CL
							on CL.BE_ID = T.BE_ID
						LEFT Outer Join src_procede_db.dbo.get_att_cov_CovPremRtData CPR
							on CPR.BE_ID = T.BE_ID
				Group by
						T.BE_ID
						,T.PLCY_CD
						,[START_DATE]
						,[END_DATE]
						,BE_NAME
						,COV_CD
						,MSTR_PLCY_CD
						,COV_ENDRSMT_NUM
						,COV_TYPE
						,COV_CAT
						,COV_START_DT
						,COV_END_DT
						,CL.COV_LIMIT_AMT
						,COV_DED1
						,COV_DED2
						,COV_PREM
						,COV_ORIG_CURR
						,DED1_CURR
						,DED2_CURR
						,CL.COV_LIMIT_USD
						,COV_DED1_USD
						,COV_DED2_USD
						,COV_PREM_USD
						,CPR.COV_PREM_RT
						,COV_EXCH_RT
						,COV_RTNG_BASIS_AMT
						,COV_FLG_1
						,COV_FLG_2
						,COV_FLG_3
						,COV_NBR_1
						,COV_EXT_CD_1
						,COV_EXT_CD_2
						,COV_EXT_DT_1
						,COV_EXT_DT_2
						,COV_EXT_DT_3
						,COV_EXT_DT_4
						,COV_EXT_NBR_1
						,COV_EXT_NBR_2
						,COV_EXT_NBR_3
						,COV_EXT_NBR_4
						,COV_EXT_NBR_5
						,COV_EXT_NBR_6
						,COV_EXT_REF_1
						,COV_EXT_REF_2
						,COV_NARTVE
						,NJ_SURPLUS
						,AUDITABLE
						,ADMITTED
						,EXEMPT
						,SUBPROD_COMMISSION_PCT
				
			END
		END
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

