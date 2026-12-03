-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROCEDE_SEVERITY_POLICY


CREATE PROCEDURE dbo.usp_load_LOOKUP_PROCEDE_SEVERITY_POLICY
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROCEDE_SEVERITY_POLICY
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PROCEDE_SEVERITY_POLICY.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	**		28Sep2017	Carlos G		Performance tunning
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PROCEDE_SEVERITY_POLICY

			 -- unattached policy

        INSERT  EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_POLICY
                ( Policy_Number ,
                  Ceded_Policy_Number ,
                  Claim_Master_Reference ,
                  Ceded_Policy_Name ,
                  DR_Defense_In_Out ,
                  DR_Primary_Excess ,
                  Assured_Legal_Name ,
                  Inception_Date ,
                  Expiry_Date ,
                  Insurer_Legal_Name ,
                  Product_Code ,
                  Assured_State ,
                  Ceded_Expiry_Date ,
                  Ceded_Inception_Date ,
                  AGG_LIAB_LIMIT_USD ,
                  Occurrence_Limit__USD_ ,
                  Occurrence_Attachment__USD_ ,
                  SIR_LIMIT_USD ,
                  Loss_Area_Code ,
                  Ceded_Policy_Type ,
                  ASSRD_TICKER
					
                )
                SELECT DISTINCT
                        T1.PLCY_NBR AS Policy_Number ,
                        T2.PLCY_NBR AS Ceded_Policy_Number ,
                        MAP_CLM.CLM_MSTR_REF AS Claim_Master_Reference ,
                        T2.PLCY_NAME AS Ceded_Policy_Name ,
                        ATT_PLCY.DR_SUBDEFENSEIVO AS DR_Defense_In_Out ,
                        ATT_PLCY.DR AS DR_Primary_Excess ,
                        T1.ASSRD_LEGAL_NM AS Assured_Legal_Name ,
                        T1.INCEPT__1 AS Inception_Date ,
                        T1.EXP__1 AS Expiry_Date ,
                        T1.INSRD_LEGAL_NM AS Insurer_Legal_Name ,
                        T1.PROD_CD AS Product_Code ,
                        T1.ASSRD_ST AS Assured_State ,
                        T2.EXP__1 AS Ceded_Expiry_Date ,
                        T2.INCEPT__1 AS Ceded_Inception_Date ,
                        T1.AGG_LIAB_LIMIT * T1.AGG_LIAB_EXCH_RT AS AGG_LIAB_LIMIT_USD ,
                        T1.OCC_LIMIT1 * T1.OCC_EXCH_RT AS Occurrence_Limit__USD_ ,
                        T1.OCC_ATTACH * T1.OCC_EXCH_RT AS Occurrence_Attachment__USD_ ,
                        T1.SIR_LIMIT * T1.SIR_EXCH_RT AS SIR_LIMIT_USD ,
                        MAP_CLM.LOSS_AREA_CD AS Loss_Area_Code ,
                        T2.PLCY_TYPE_NAME AS Ceded_Policy_Type ,
                        ASSRD_TICKER
                FROM    ( ( ( ( SELECT  DR_SUBDEFENSEIVO, DR, MSTR_PLCY_CD
                                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY
                                WHERE   NOT ATT_PLCY.ICP IS NULL
                              ) ATT_PLCY
                              INNER JOIN ( SELECT   MAP_POLICY_DIRECT.BE_ID AS BE_ID ,
                                                    MAP_POLICY_DIRECT.PROD_CD AS PROD_CD ,
                                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD AS MSTR_PLCY_CD ,
                                                    MAP_POLICY_DIRECT.INSRD_LEGAL_NM AS INSRD_LEGAL_NM ,
                                                    MAP_POLICY_DIRECT.ASSRD_LEGAL_NM AS ASSRD_LEGAL_NM ,
                                                    MAP_POLICY_DIRECT.ASSRD_ST AS ASSRD_ST ,
                                                    MAP_POLICY_DIRECT.PLCY_NBR AS PLCY_NBR ,
                                                    ATT_PLCY_SECT_DET_DIRECT.AGG_LIAB_LIMIT AS AGG_LIAB_LIMIT ,
                                                    ATT_PLCY_SECT_DET_DIRECT.AGG_LIAB_EXCH_RT AS AGG_LIAB_EXCH_RT ,
                                                    ATT_PLCY_SECT_DET_DIRECT.OCC_LIMIT AS OCC_LIMIT1 ,
                                                    ATT_PLCY_SECT_DET_DIRECT.OCC_ATTACH AS OCC_ATTACH ,
                                                    ATT_PLCY_SECT_DET_DIRECT.OCC_EXCH_RT AS OCC_EXCH_RT ,
                                                    ATT_PLCY_SECT_DET_DIRECT.SIR_LIMIT AS SIR_LIMIT ,
                                                    ATT_PLCY_SECT_DET_DIRECT.SIR_EXCH_RT AS SIR_EXCH_RT ,
                                                    MAP_POLICY_DIRECT.INCEPT__1 AS INCEPT__1 ,
                                                    MAP_POLICY_DIRECT.EXP__1 AS EXP__1 ,
                                                    ASSRD_TICKER
                                           FROM     EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_DIRECT ,
                                                    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_DIRECT ,
                                                    EDW_PREPROD.dbo.ATT_COV_EDW ATT_PLCY_COV_DIRECT
                                           WHERE    MAP_POLICY_DIRECT.PLCY_SECT_DET = ATT_PLCY_SECT_DET_DIRECT.BE_ID
                                                    AND MAP_POLICY_DIRECT.COV = ATT_PLCY_COV_DIRECT.BE_ID
                                                    AND ATT_PLCY_COV_DIRECT.START_DATE <= GETDATE()
                                                    AND ATT_PLCY_COV_DIRECT.END_DATE > GETDATE()
                                                    AND ATT_PLCY_SECT_DET_DIRECT.START_DATE <= GETDATE()
                                                    AND ATT_PLCY_SECT_DET_DIRECT.END_DATE > GETDATE()
                                         ) T1 ON ATT_PLCY.MSTR_PLCY_CD = T1.MSTR_PLCY_CD
                            )
                            INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting RS_Direct_Underwriting ON T1.BE_ID = RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID
                          )
                          INNER JOIN ( SELECT   MAP_POLICY_CEDED.BE_ID AS BE_ID ,
                                                MAP_POLICY_CEDED.PLCY_TYPE_NAME AS PLCY_TYPE_NAME ,
                                                MAP_POLICY_CEDED.PLCY_NAME AS PLCY_NAME ,
                                                MAP_POLICY_CEDED.PLCY_NBR AS PLCY_NBR ,
                                                MAP_POLICY_CEDED.INCEPT__1 AS INCEPT__1 ,
                                                MAP_POLICY_CEDED.EXP__1 AS EXP__1
                                       FROM     EDW_PREPROD.dbo.MAP_POLICY_RI MAP_POLICY_CEDED ,
                                                EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_CEDED ,
                                                EDW_PREPROD.dbo.ATT_COV_EDW ATT_PLCY_COV_CEDED
                                       WHERE    MAP_POLICY_CEDED.PLCY_SECT_DET = ATT_PLCY_SECT_DET_CEDED.BE_ID
                                                AND MAP_POLICY_CEDED.COV = ATT_PLCY_COV_CEDED.BE_ID
                                                AND ATT_PLCY_COV_CEDED.START_DATE <= GETDATE()
                                                AND ATT_PLCY_COV_CEDED.END_DATE > GETDATE()
                                                AND ATT_PLCY_SECT_DET_CEDED.START_DATE <= GETDATE()
                                                AND ATT_PLCY_SECT_DET_CEDED.END_DATE > GETDATE()
                                     ) T2 ON T2.BE_ID = RS_Direct_Underwriting.CEDED_MSTR_PLCY_OID
                        )
                        FULL OUTER JOIN ( SELECT    MAP_CLM.BE_ID AS BE_ID ,
                                                    MAP_CLM.LOSS_AREA_CD AS LOSS_AREA_CD ,
                                                    MAP_CLM.CLM_MSTR_REF AS CLM_MSTR_REF
                                          FROM      EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
                                          WHERE     MAP_CLM.clm_mstr_ref <> '-9999'
                                                    AND MAP_CLM.CLM_SECT <> '$NOOID'
                                        ) MAP_CLM ON MAP_CLM.BE_ID = RS_Direct_Underwriting.CLM_SECT_OID
                WHERE   T2.PLCY_NAME <> 'Uncoded'
		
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

