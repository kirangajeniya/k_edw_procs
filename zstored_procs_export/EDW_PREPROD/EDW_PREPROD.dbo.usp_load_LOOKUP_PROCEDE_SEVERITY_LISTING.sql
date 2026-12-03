-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROCEDE_SEVERITY_LISTING


CREATE PROCEDURE dbo.usp_load_LOOKUP_PROCEDE_SEVERITY_LISTING
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROCEDE_SEVERITY_LISTING
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PROCEDE_SEVERITY_LISTING.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PROCEDE_SEVERITY_LISTING

        INSERT  EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_LISTING
                ( Policy_Number ,
                  Claim_Master_Reference ,
                  Severe_Reportable ,
                  Claimant_Legal_Name ,
                  Claim_Date ,
                  Advised_Date ,
                  Event_Date ,
                  Cause_of_Loss_Name ,
                  Nature_of_Injury ,
                  Severity_Code ,
                  Claim_Status_Name ,
                  Gross_Indemnity_Paid__USD_ ,
                  Gross_Defense_Paid__USD_ ,
                  Gross_ALAE_Paid__USD_ ,
                  Gross_Subrogation_Paid__USD_ ,
                  Gross_Loss___ALAE_Paid__USD_ ,
                  Gross_Indemnity_Reserve__USD_ ,
                  Gross_Defense_Reserve__USD_ ,
                  Gross_ALAE_Reserve__USD_ ,
                  CLM_RES_USD ,
                  CLM_INCURRED_USD ,
                  Indemnity_Incurred__USD_ ,
                  Defense_Incurred__USD_ ,
                  LAE_Incurred__USD_ ,
                  CLM_SUB_RES_USD ,
                  Occurence_Limit__USD_ ,
                  OCC_ATTACH_USD ,
                  AGG_LIAB_LIMIT_USD ,
                  PER_CLAIM_DEDUCTIBLE ,
                  Claimant_Domicile_State_Name ,
                  Loss_Area_Code ,
                  Claimant_Loss_Description ,
                  Incident_Description ,
                  ClaimTransactionDate ,
                  AttachmentDate
					
                )
                SELECT  T1.PLCY_NBR AS Policy_Number ,
                        MAP_CLM.CLM_MSTR_REF AS Claim_Master_Reference ,
                        MAP_CLM.SEVERE_REPORTABLE AS Severe_Reportable ,
                        MAP_CLM.CLMT_LGL_NAME AS Claimant_Legal_Name ,
                        MAP_CLM.CLAIM_MADE_DATE AS Claim_Date ,
                        MAP_CLM.ADVSD_DT AS Advised_Date ,
                        MAP_CLM.EVNT_DT AS Event_Date ,
                        MAP_CLM.CLAIM_CAUSE_GROUP_DESC + ' '
                        + MAP_CLM.LOSS_CAUSE_NAME AS Cause_of_Loss_Name ,
                        MAP_CLM.NATURE_OF_INJURY_DESC AS Nature_of_Injury ,
                        MAP_CLM.SEVERITY_CODE AS Severity_Code ,
                        MAP_CLM.CLM_STAT_NAME AS Claim_Status_Name ,
                        SUM(RS_Direct_Claims.CLM_IND_PD_USD) AS Gross_Indemnity_Paid__USD_ ,
                        SUM(RS_Direct_Claims.CLM_DEF_PD_USD) AS Gross_Defense_Paid__USD_ ,
                        SUM(RS_Direct_Claims.CLM_ALAE_PD_USD) AS Gross_ALAE_Paid__USD_ ,
                        SUM(RS_Direct_Claims.CLM_SUB_PD_USD) AS Gross_Subrogation_Paid__USD_ ,
                        SUM(RS_Direct_Claims.CLM_PD_USD) AS Gross_Loss___ALAE_Paid__USD_ ,
                        SUM(RS_Direct_Claims.CLM_IND_RES_USD) AS Gross_Indemnity_Reserve__USD_ ,
                        SUM(RS_Direct_Claims.CLM_DEF_RES_USD) AS Gross_Defense_Reserve__USD_ ,
                        SUM(RS_Direct_Claims.CLM_ALAE_RES_USD) AS Gross_ALAE_Reserve__USD_ ,
                        SUM(RS_Direct_Claims.CLM_RES_USD) AS CLM_RES_USD ,
                        SUM(RS_Direct_Claims.CLM_PD_USD
                            + RS_Direct_Claims.CLM_RES_USD) AS CLM_INCURRED_USD ,
                        SUM(CASE WHEN MAP_CLM_MVMT_TYPE2.CLM_MVMT_TYP2_CD = 'IND'
                                 THEN RS_Direct_Claims.CLM_PD_USD
                                      + RS_Direct_Claims.CLM_RES_USD
                                 ELSE 0
                            END) AS Indemnity_Incurred__USD_ ,
                        SUM(CASE WHEN MAP_CLM_MVMT_TYPE2.CLM_MVMT_TYP2_CD = 'DEF'
                                 THEN RS_Direct_Claims.CLM_PD_USD
                                      + RS_Direct_Claims.CLM_RES_USD
                                 ELSE 0
                            END) AS Defense_Incurred__USD_ ,
                        SUM(CASE WHEN MAP_CLM_MVMT_TYPE2.CLM_MVMT_TYP2_CD = 'ALA'
                                 THEN RS_Direct_Claims.CLM_PD_USD
                                      + RS_Direct_Claims.CLM_RES_USD
                                 ELSE 0
                            END) AS LAE_Incurred__USD_ ,
                        SUM(RS_Direct_Claims.CLM_SUB_RES_USD) AS CLM_SUB_RES_USD ,
                        T1.OCC_LIMIT * T1.OCC_EXCH_RT AS Occurence_Limit__USD_ ,
                        T1.OCC_ATTACH * T1.OCC_EXCH_RT AS OCC_ATTACH_USD ,
                        T4.AGG_LIAB_LIMIT * T4.AGG_LIAB_EXCH_RT AS AGG_LIAB_LIMIT_USD ,
                        MAP_CLM.PER_CLAIM_DEDUCTIBLE AS PER_CLAIM_DEDUCTIBLE ,
                        MAP_CLM.CLMT_DOM_ST_NM AS Claimant_Domicile_State_Name ,
                        MAP_CLM.LOSS_AREA_CD AS Loss_Area_Code ,
                        MAP_CLM.CLAIMANTLOSSDESCRIPTION AS Claimant_Loss_Description ,
                        MAP_CLM.INCIDENT_DESC AS Incident_Description ,
                        mte.K2PERIOD_OF_TIME AS ClaimTransactionDate ,
                        ATTCH_DT AS AttachmentDate
                FROM    ( ( SELECT  MAP_CLM.BE_ID AS BE_ID ,
                                    MAP_CLM.CLM_STAT_NAME AS CLM_STAT_NAME ,
                                    MAP_CLM.LOSS_CAUSE_NAME AS LOSS_CAUSE_NAME ,
                                    MAP_CLM.LOSS_AREA_CD AS LOSS_AREA_CD ,
                                    MAP_CLM.EVNT_DT AS EVNT_DT ,
                                    MAP_CLM.ADVSD_DT AS ADVSD_DT ,
                                    MAP_CLM.CLM_MSTR_REF AS CLM_MSTR_REF ,
                                    MAP_CLM.CLMT_LGL_NAME AS CLMT_LGL_NAME ,
                                    MAP_CLM.CLMT_DOM_ST_NM AS CLMT_DOM_ST_NM ,
                                    MAP_CLM.MSTR_PLCY_PARENT AS MSTR_PLCY_PARENT ,
                                    MAP_CLM.SEVERITY_CODE AS SEVERITY_CODE ,
                                    MAP_CLM.SEVERE_REPORTABLE AS SEVERE_REPORTABLE ,
                                    MAP_CLM.CLAIM_CAUSE_GROUP_DESC AS CLAIM_CAUSE_GROUP_DESC ,
                                    MAP_CLM.NATURE_OF_INJURY_DESC AS NATURE_OF_INJURY_DESC ,
                                    MAP_CLM.INCIDENT_DESC AS INCIDENT_DESC ,
                                    MAP_CLM.CLAIM_MADE_DATE AS CLAIM_MADE_DATE ,
                                    MAP_CLM.CLAIMANTLOSSDESCRIPTION AS CLAIMANTLOSSDESCRIPTION ,
                                    MAP_CLM.PER_CLAIM_DEDUCTIBLE AS PER_CLAIM_DEDUCTIBLE ,
                                    MAP_CLM.ATTCH_DT
                            FROM    EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
                            WHERE   MAP_CLM.clm_mstr_ref <> '-9999'
                                    AND MAP_CLM.CLM_SECT <> '$NOOID'
                          ) MAP_CLM
                          INNER JOIN ( SELECT   MAP_POLICY_CLAIM.BE_ID AS BE_ID ,
                                                MAP_POLICY_CLAIM.PLCY_NBR AS PLCY_NBR ,
                                                ATT_PLCY_SECT_DET_CLAIM.OCC_LIMIT AS OCC_LIMIT ,
                                                ATT_PLCY_SECT_DET_CLAIM.OCC_ATTACH AS OCC_ATTACH ,
                                                ATT_PLCY_SECT_DET_CLAIM.OCC_EXCH_RT AS OCC_EXCH_RT
                                       FROM     ( SELECT    BE_ID ,
                                                            PLCY_NBR ,
                                                            PLCY_SECT_DET ,
                                                            COV
                                                  FROM      ( SELECT
                                                              BE_ID ,
                                                              PLCY_NBR ,
                                                              PLCY_SECT_DET ,
                                                              COV
                                                              FROM
                                                              EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                                                              UNION
                                                              SELECT
                                                              BE_ID ,
                                                              PLCY_NBR ,
                                                              PLCY_SECT_DET ,
                                                              COV
                                                              FROM
                                                              EDW_PREPROD.dbo.MAP_POLICY_RI
                                                            ) MAP_POLICY_CLAIM
                                                ) MAP_POLICY_CLAIM ,
                                                EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_CLAIM ,
                                                EDW_PREPROD.dbo.ATT_COV_EDW ATT_PLCY_COV_CLAIM
                                       WHERE    MAP_POLICY_CLAIM.PLCY_SECT_DET = ATT_PLCY_SECT_DET_CLAIM.BE_ID
                                                AND MAP_POLICY_CLAIM.COV = ATT_PLCY_COV_CLAIM.BE_ID
                                                AND ATT_PLCY_COV_CLAIM.START_DATE <= GETDATE()
                                                AND ATT_PLCY_COV_CLAIM.END_DATE > GETDATE()
                                                AND ATT_PLCY_SECT_DET_CLAIM.START_DATE <= GETDATE()
                                                AND ATT_PLCY_SECT_DET_CLAIM.END_DATE > GETDATE()
                                     ) T1 ON MAP_CLM.MSTR_PLCY_PARENT = T1.BE_ID
                        )
                        LEFT OUTER JOIN ( ( ( EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims
                                              INNER JOIN ( SELECT
                                                              *
                                                           FROM
                                                              EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MAP_CLM_MVMT_TYPE2
                                                           WHERE
                                                              MAP_CLM_MVMT_TYPE2.START_DATE <= GETDATE()
                                                              AND MAP_CLM_MVMT_TYPE2.END_DATE > GETDATE()
                                                         ) MAP_CLM_MVMT_TYPE2 ON RS_Direct_Claims.CLAIM_MVMT_TYPE_2_OID = MAP_CLM_MVMT_TYPE2.BE_ID
                                            )
                                            INNER JOIN ( SELECT
                                                              be_id ,
                                                              K2PERIOD_OF_TIME
                                                         FROM EDW_PREPROD.dbo.MAP_TIME
                                                         WHERE
                                                              END_DATE = '12/31/9999'
                                                       ) mte ON RS_Direct_Claims.TRANSACTION_DATE_DAY__OID = mte.BE_ID
                                          )
                                          INNER JOIN ( SELECT MAP_POLICY_DIRECT.BE_ID AS BE_ID ,
                                                              ATT_PLCY_SECT_DET_DIRECT.AGG_LIAB_LIMIT AS AGG_LIAB_LIMIT ,
                                                              ATT_PLCY_SECT_DET_DIRECT.AGG_LIAB_EXCH_RT AS AGG_LIAB_EXCH_RT
                                                       FROM   EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_DIRECT ,
                                                              EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_DIRECT ,
                                                              EDW_PREPROD.dbo.ATT_COV_EDW ATT_PLCY_COV_DIRECT
                                                       WHERE  MAP_POLICY_DIRECT.PLCY_SECT_DET = ATT_PLCY_SECT_DET_DIRECT.BE_ID
                                                              AND MAP_POLICY_DIRECT.COV = ATT_PLCY_COV_DIRECT.BE_ID
                                                              AND ATT_PLCY_COV_DIRECT.START_DATE <= GETDATE()
                                                              AND ATT_PLCY_COV_DIRECT.END_DATE > GETDATE()
                                                              AND ATT_PLCY_SECT_DET_DIRECT.START_DATE <= GETDATE()
                                                              AND ATT_PLCY_SECT_DET_DIRECT.END_DATE > GETDATE()
                                                     ) T4 ON T4.BE_ID = RS_Direct_Claims.DIRECT_MSTR_PLCY_OID
                                        ) ON MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
			 --where MAP_CLM.SEVERE_REPORTABLE = 'Y' or ((RS_Direct_Claims.CLM_IND_PD_USD + RS_Direct_Claims.CLM_IND_RES_USD) + RS_Direct_Claims.CLM_RES_USD) + ((RS_Direct_Claims.CLM_PD_USD + RS_Direct_Claims.CLM_RES_USD) + case  when (MAP_CLM_MVMT_TYPE2.CLM_MVMT_TYP2_CD = 'IND') then (RS_Direct_Claims.CLM_PD_USD + RS_Direct_Claims.CLM_RES_USD) else 0 end ) <> 0
                GROUP BY T1.PLCY_NBR ,
                        MAP_CLM.CLM_MSTR_REF ,
                        MAP_CLM.SEVERE_REPORTABLE ,
                        MAP_CLM.CLMT_LGL_NAME ,
                        MAP_CLM.CLAIM_MADE_DATE ,
                        MAP_CLM.ADVSD_DT ,
                        MAP_CLM.EVNT_DT ,
                        MAP_CLM.CLAIM_CAUSE_GROUP_DESC + ' '
                        + MAP_CLM.LOSS_CAUSE_NAME ,
                        MAP_CLM.NATURE_OF_INJURY_DESC ,
                        MAP_CLM.SEVERITY_CODE ,
                        MAP_CLM.CLM_STAT_NAME ,
                        T1.OCC_LIMIT * T1.OCC_EXCH_RT ,
                        T1.OCC_ATTACH * T1.OCC_EXCH_RT ,
                        T4.AGG_LIAB_LIMIT * T4.AGG_LIAB_EXCH_RT ,
                        MAP_CLM.PER_CLAIM_DEDUCTIBLE ,
                        MAP_CLM.CLMT_DOM_ST_NM ,
                        MAP_CLM.LOSS_AREA_CD ,
                        MAP_CLM.CLAIMANTLOSSDESCRIPTION ,
                        MAP_CLM.INCIDENT_DESC ,
                        mte.K2PERIOD_OF_TIME ,
                        MAP_CLM.ATTCH_DT 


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

