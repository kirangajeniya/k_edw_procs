-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Claim


CREATE PROCEDURE [SSIS].[usp_LLYDS_Claim]

AS


/*****************************************************************************
            **   Name:  [SSIS].[usp_LLYDS_Claim]
            **   Desc:     refreshes table data from source
            **   Tables:   Edw_Staging.SSIS.STG_CLM_CBE_Claim_LLYDS
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    09/24/2010    epinkhasov       Generate a table STG_CLM_CBE_Claim_LLYDS in EDW_Stagin using source OB tables
            **	  17Jan2012		SHirbour		 Correct data mappings
            **
 ******************************************************************************/




 SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 


TRUNCATE TABLE EDW_Staging.dbo.STG_CLM_CBE_Claim_LLYDS

INSERT INTO EDW_Staging.dbo.STG_CLM_CBE_Claim_LLYDS
(
	 
	  lClaimKey
	  ,lPolicySectionKey
      ,CLM_CD
      ,CLM_NAME
      ,CLM_MST_REF
      ,MSTR_PLCY_CD
      ,CLM_TYPE_CD
      ,CLM_STAT_CD
      ,LOSS_BRKR_REF1
      ,LOSS_BRKR_REF2
      ,DT_LOSS_FROM
      ,DT_LOSS_TO
      ,EVNT_DT
      ,ADVSD_DT
      ,ATTACH_DT
      ,DT_LAST_MVMT
      ,DT_LAST_SEEN
      ,NEXT_REV_DT
      ,DT_LAST_UPDT
      ,CLM_CLSD_DT
      ,DT_LOSS_QUAL_CD
      ,LVL1_CAT_CD
      ,LVL2_CAT_CD
      ,LVL3_CAT_CD
      ,HNDL_BRANCH_CD
      ,ORGN_BRANCH_CD
      ,SBRGTN_CD
      ,DNL_REASON_CD
      ,ACTN_CD
      ,CLM_HNDLR_CD
      ,EMP_CLM_HNDLR_CD
      ,INTGRTD_OCC_CD
      ,NRTV_GRP_CD
      ,CLMT_CD
      ,LOSS_BRKR_CD
      ,ASSRD_CD
      ,USR_LAST_UPDT_CD
      ,LOSS_AREA_CD
      ,LOSS_CAUSE_CD
      ,LOSS_ANLYS2_CD
      ,LOSS_ANLYS3_CD
      ,LOSS_ANLYS4_CD
      ,ADVICE_TYPE_QUALIFIER
      ,LOSS_AREA_DESC

      ---Claim section fields
      
  )
  
  SELECT 
 
  lClaimKey								= CL.lClaimKey
  ,lPolicySectionKey					= CL.lPolicySectionKey
 
  ,CLM_CD								= 'LCL' + CONVERT(VARCHAR(50),CL.lClaimKey)
  ,CLM_NAME								= COALESCE(convert(varchar(200),CL.sClaimDescription),'Uncoded')---changed 17Jan2012 smjh
  ,CLM_MST_REF							= convert(varchar(100),CL.sClaimReference)
  ,MSTR_PLCY_CD							= convert(varchar(100),SD.SectionDetailCode)
  ,CLM_TYPE_CD							= '1'								---ATT_CLM_TYP Claim
  --,CLM_STAT_CD							= 'LR' + CONVERT(VARCHAR(25),ESM.lEntitystatememberKey)
  ,CLM_STAT_CD							= case when sEntityStateMember = 'Closed' then 	'4' else 'LR' + CONVERT(VARCHAR(25),ESM.lEntitystatememberKey) end
  ,LOSS_BRKR_REF1						= COALESCE(convert(varchar(200),C.sBrokerCode),'Uncoded')
  ,LOSS_BRKR_REF2						= convert(varchar(200),Company_BrokerCode)
  --,DT_LOSS_FROM							= COALESCE(CONVERT(VARCHAR(10),CL.dtLossFrom,101),'01/01/1900')
  ,DT_LOSS_FROM							= case when isnull(CL.dtLossFrom,0)=0 THEN CONVERT(VARCHAR(10),CL.dtClaimMadeFrom,101) ELSE CONVERT(VARCHAR(10),CL.dtLossFrom,101) END
  ,DT_LOSS_TO							= COALESCE(CONVERT(VARCHAR(10),CL.dtLossTo,101),'01/01/1900')--CL.dtLossTo
  ,EVNT_DT								= '01/01/1900'
  ,ADVSD_DT								= COALESCE(CONVERT(VARCHAR(10),CL.dtClaim1stReported,101),'01/01/1900')
  ,ATTACH_DT							= COALESCE(CONVERT(VARCHAR(10),CL.dtClaim1stReported,101),'01/01/1900') ---changed 17Jan2012 smjh
  ,DT_LAST_MVMT							= COALESCE(CONVERT(VARCHAR(10),CAST(CM.DT_LAST_MVMT AS DATETIME),101),'01/01/1900')--CM.DT_LAST_MVMT				
  ,DT_LAST_SEEN							= COALESCE(CONVERT(VARCHAR(10),LUPD.LastUpdatedDate,101),'01/01/1900')  --changed 17Jan2012 smjh--
  ,NEXT_REV_DT							= COALESCE(CONVERT(VARCHAR(10),CL.dtReviewed,101),'01/01/1900')	--changed 17Jan2012 smjh
  ,DT_LAST_UPDT							= COALESCE(CONVERT(VARCHAR(10),LUPD.LastUpdatedDate,101),'01/01/1900')
  ,CLM_CLSD_DT							= COALESCE(CONVERT(VARCHAR(10),CL.dtClosed,101),'01/01/1900')
  ,DT_LOSS_QUAL_CD						= '-9999'
  ,LVL1_CAT_CD							= COALESCE(Cat.CAT_CD,'-9999')
  ,LVL2_CAT_CD							= '-9999'
  ,LVL3_CAT_CD							= '-9999'
  ,HNDL_BRANCH_CD						= 'LLY'
  ,ORGN_BRANCH_CD						= '-9999'
  ,SBRGTN_CD							= '-9999'
  ,DNL_REASON_CD						= '-9999'
  ,ACTN_CD								= case when tosc.sCode is null then '-9999' else 'CS' + tosc.sCode end 
  ,CLM_HNDLR_CD							= '-9999'
  ,EMP_CLM_HNDLR_CD						= COALESCE(P.Employee_UnderwriterCode,'-9999')
  ,INTGRTD_OCC_CD						= '-9999'
  ,NRTV_GRP_CD							= '-9999' 
  ,CLMT_CD							= P.Company_AssuredCode--changed 17Jan2012 smjh
  ,LOSS_BRKR_CD							= P.Company_BrokerCode
  ,ASSRD_CD							= P.Company_AssuredCode
  ,USR_LAST_UPDT_CD						= '-9999'
  ,LOSS_AREA_CD							= '-9999'							
  ,LOSS_CAUSE_CD						= COALESCE(LC.LOSS_ANLYS_CD,'-9999')
  ,LOSS_ANLYS2_CD						= '-9999'
  ,LOSS_ANLYS3_CD						= '-9999'
  ,LOSS_ANLYS4_CD						= '-9999'
  ,ADVICE_TYPE_QUALIFIER				= 'Uncoded'
  ,LOSS_AREA_DESC						= CL.sLocationDescription
  


FROM SRC_LLOYDS_DB.dbo.Claim CL 
INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON CL.lPolicySectionKey=PS.lPolicySectionKey
JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON PS.lOriginalPolicySectionKey=SD.lOriginalPolicySectionKey---transaction has to be joined with loriginal
JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS P
ON P.lPolicyKey=SD.lPolicyKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
ON EIS.lInstanceKey = CL.lClaimKey 
INNER JOIN src_lloyds_db.dbo.EntitystateMembers ESM 
ON ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey


---LKPS
LEFT JOIN SRC_LLOYDS_DB.dbo.Contact C
ON C.lContactKey=CL.lBrokerKey

LEFT JOIN

(
SELECT   lClaimKey,  MAX(CONVERT(varchar(50),dtMovementDate)) as DT_LAST_MVMT         
FROM SRC_LLOYDS_DB.dbo.ClaimMovement CM
GROUP BY  lClaimKey
) CM

ON CM.lClaimKey=CL.lClaimKey

LEFT JOIN  
(
	SELECT b.dtDateAmended AS  LastUpdatedDate,ISNULL(c.sFullName, sname) As sSecurityUserName,
	CL.lClaimKey,
	ROW_NUMBER() OVER (PARTITION BY CL.lClaimKey ORDER BY b.dtDateAmended DESC) AS RowNum		   
	FROM SRC_LLOYDS_DB.dbo.AuditRows a
	INNER JOIN SRC_LLOYDS_DB.dbo.AuditHeader b ON a.lAuditHeaderKey = b.lAuditHeaderKey
	LEFT JOIN SRC_LLOYDS_DB.dbo.vSecurityUsers c ON c.lSecurityUserKey = b.lSecurityUserKey
	INNER JOIN SRC_LLOYDS_DB.dbo.Claim CL on CL.lClaimKey= a.lAuditObjectInstanceKey
	WHERE 1=1
	AND a.lAuditObjectKey = (select lentitykey from SRC_LLOYDS_DB.dbo.entity where stable =  'Claim') --614
	AND b.nAuditObject = 1 -- LEAVE HARDCODED TO 1 WHICH IS TABLE, WE ALSO AUDIT METADATA CHANGE WHICH YOU WILL NOT BE CONCERNED WITH
)LUPD

ON LUPD.lClaimKey=CL.lClaimKey

LEFT JOIN EDW_Staging.dbo.STG_CLM_CBE_Catastrophe_LLYDS CAT
ON CL.lCatCodeKey=Cat.lCatCodeKey

LEFT JOIN EDW_Staging.dbo.STG_CLM_CBE_LossCause_LLYDS LC
ON CL.lTypeOfLossKey=LC.lTypeOfLossKey

LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.TypeOfServerityCode tosc
on CL.lTypeOfServerityCodeKey = tosc.lTypeOfServerityCodeKey

WHERE EIS.lEntityKey=445
AND (LUPD.RowNum=1 OR LUPD.RowNum IS NULL)

UPDATE CL
SET LOSS_AREA_CD=LA.LOSS_AREA_CD
FROM EDW_Staging.dbo.STG_CLM_CBE_Claim_LLYDS CL
JOIN EDW_Staging.dbo.STG_CLM_CBE_LossArea_LLYDS LA
ON LA.LOSS_AREA_NAME=CL.LOSS_AREA_DESC
                                                                                                
                                /*Gather info for etl_controller*/
                                                
					SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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

END


