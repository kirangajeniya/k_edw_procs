-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_clean_genius_earnings


CREATE PROCEDURE legacy.usp_clean_genius_earnings
AS 

/*
 *	Name:			legacy.usp_clean_genius_earnings
 *	Author:			Neil Reilly
 *	Date:			2011-05-07
 *	Description:	
 *	Revision:		7/13/12 tap Update to fix policies not being 100% fully earned when expired
 *	Revision:		2/7/13  tap Change proc to build genius earnings in a new table and then replace old table when earnings is built
 *	Revision:		3/21/13  tap MGM runoff policy U003758459/001 change USBusinessType to 'Brokerage'
 *	Revision:		10/25/13 tq fix product group for aviation
 *	Revision:		6/16/15 tap remove openbox risk country update, use risk country from mpd
 *	         		2016-11-04 T.Pickrell - Update policy data from genius_policy_details table
 *					2021-04-08 G.Eastaugh - Add mapping for actuarial lob from DM_DataStandard for AsiaPac policies
 *	         		2025-10-07 T.Pickrell - Remove CededPolicyName and CededPolicyType from delta check as they are now sourced from map_policy_ri in tbl_ep_gp
 */

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					
		SELECT curr.[PolicySectionDetailCode],curr.[RIPolicySectionDetailCode],curr.[Policy Number]
		into #tmp_delta_geniusob
		  FROM [AW_EDW].[legacy].[genius_policy_details] curr
			inner join [AW_EDW].[legacy].[genius_policy_details_previous] prev
				ON curr.PolicySectionDetailCode = prev.PolicySectionDetailCode
				AND curr.[Policy Number] = prev.[Policy Number]
				AND curr.RIPolicySectionDetailCode = prev.RIPolicySectionDetailCode 
		--where isnull(curr.[CededPolicyName],'*') <> isnull(prev.CededPolicyName,'*') or
		Where isnull(curr.[Policy Type],'*') <> isnull(prev.[Policy Type],'*') or
			  curr.[Inception Date] <> prev.[Inception Date] or
			  isnull(curr.[Policy Status],'*') <> isnull(prev.[Policy Status],'*') or
			  curr.[Expiry Date] <> prev.[Expiry Date] or
			  isnull(curr.[Product Group Name],'*') <> isnull(prev.[Product Group Name],'*') or
			  isnull(curr.[Section Name],'*') <> isnull(prev.[Section Name],'*') or
			  isnull(curr.[PUC],'*') <> isnull(prev.PUC,'*') or
			  isnull(curr.[PUC Code],'*') <> isnull(prev.[PUC Code],'*') or
			  isnull(curr.[Policy Coverage Type Code],'*') <> isnull(prev.[Policy Coverage Type Code],'*') or
			  isnull(curr.[Policy Coverage Type],'*') <> isnull(prev.[Policy Coverage Type],'*') or
			  isnull(curr.[Broker Code],'*') <> isnull(prev.[Broker Code],'*') or
			  isnull(curr.[Broker Name],'*') <> isnull(prev.[Broker Name],'*') or
			  isnull(curr.[Assured Name],'*') <> isnull(prev.[Assured Name],'*') or
			  isnull(curr.[Assured DBNumber],'*') <> isnull(prev.[Assured DBNumber],'*') or
			  isnull(curr.[Assured Country],'*') <> isnull(prev.[Assured Country],'*') or
			  isnull(curr.[Assured Region],'*') <> isnull(prev.[Assured Region],'*') or
			  isnull(curr.[Assured State],'*') <> isnull(prev.[Assured State],'*') or
			  isnull(curr.[Underwriter Name],'*') <> isnull(prev.[Underwriter Name],'*') or
			  isnull(curr.[Reassured Name],'*') <> isnull(prev.[Reassured Name],'*') or
			  isnull(curr.[Assured RPII Flag],'*') <> isnull(prev.[Assured RPII Flag],'*') or
			  isnull(curr.[Broker RPII Flag],'*') <> isnull(prev.[Broker RPII Flag],'*') or
			  isnull(curr.[Reassured RPII Flag],'*') <> isnull(prev.[Reassured RPII Flag],'*') or
			  curr.[Occurrence Limit (USD)] <> prev.[Occurrence Limit (USD)] or
			  curr.[Occurrence Part Of (USD)] <> prev.[Occurrence Part Of (USD)] or
			  curr.[Occurrence Attachment (USD)] <> prev.[Occurrence Attachment (USD)] or
			  isnull(curr.US_BUSINESS_TYPE,'*') <> isnull(prev.US_BUSINESS_TYPE,'*') or
			  isnull(curr.[BRKRGRP_NAME],'*') <> isnull(prev.BRKRGRP_NAME,'*') or
			  isnull(curr.[BRKRGRP_CD],'*') <> isnull(prev.BRKRGRP_CD,'*') or
			  isnull(curr.[PolicySource],'*') <> isnull(prev.PolicySource,'*') or
			  isnull(curr.ActuarialLOB,'*') <> isnull(prev.ActuarialLOB,'*') or
			  isnull(curr.[AssuredNAICCode],'*') <> isnull(prev.AssuredNAICCode,'*') or
			  isnull(curr.[PolicySubProduct],'*') <> isnull(prev.PolicySubProduct,'*') or
			  curr.[EXP_DATE_GEN_WARRANTIES] <> prev.EXP_DATE_GEN_WARRANTIES or
			  isnull(curr.[AwwFlag],'*') <> isnull(prev.AwwFlag,'*') or
			  isnull(curr.[MasterAffiliateFlag],'*') <> isnull(prev.MasterAffiliateFlag,'*') or
			  isnull(curr.[MasterPolicyNumber],'*') <> isnull(prev.MasterPolicyNumber,'*') or
			  isnull(curr.[AFFILIATE_BUSINESSTYPE],'*') <> isnull(prev.AFFILIATE_BUSINESSTYPE,'*') or 
			  isnull(curr.[AFFILIATE_BUSINESSTYPE_NAME],'*') <> isnull(prev.AFFILIATE_BUSINESSTYPE_NAME,'*') or 
			  isnull(curr.[AFFILIATE_BRANCH],'*') <> isnull(prev.AFFILIATE_BRANCH,'*') or 
			  isnull(curr.[AFFILIATE_BRANCH_CD],'*') <> isnull(prev.AFFILIATE_BRANCH_CD,'*') or 
			  isnull(curr.[AFFILIATE_BRANCH_NAME],'*') <> isnull(prev.AFFILIATE_BRANCH_NAME,'*') or 
			  isnull(curr.[AFFILIATE_DEPT],'*') <> isnull(prev.AFFILIATE_DEPT,'*') or 
			  isnull(curr.[AFFILIATE_DEPT_CD],'*') <> isnull(prev.AFFILIATE_DEPT_CD,'*') or 
			  isnull(curr.[AFFILIATE_DEPT_NAME],'*') <> isnull(prev.AFFILIATE_DEPT_NAME,'*') or 
			  isnull(curr.[AFFILIATE_BRCH_GROUP],'*') <> isnull(prev.AFFILIATE_BRCH_GROUP,'*') or 
			  isnull(curr.[Affiliate_Branch_Group_CD],'*') <> isnull(prev.Affiliate_Branch_Group_CD,'*') or 
			  isnull(curr.[AFFILIATE_BRANCH_GROUP_NAME],'*') <> isnull(prev.AFFILIATE_BRANCH_GROUP_NAME,'*') or 
			  isnull(curr.[AFFILIATE_PLCY_LOB],'*') <> isnull(prev.AFFILIATE_PLCY_LOB,'*') or
			  isnull(curr.[AFFILIATE_PLCY_LOB_CD],'*') <> isnull(prev.AFFILIATE_PLCY_LOB_CD,'*') or 
			  isnull(curr.[AFFILIATE_PLCY_LOB_NAME],'*') <> isnull(prev.AFFILIATE_PLCY_LOB_NAME,'*') or 
			  isnull(curr.[AFFILIATE_GL_T1CODE],'*') <> isnull(prev.AFFILIATE_GL_T1CODE,'*') or
			  --isnull(curr.[CededPolicyType],'*') <> isnull(prev.CededPolicyType,'*') or
			  isnull(curr.[YOA],'*') <> isnull(prev.YOA,'*')

		CREATE nonclustered INDEX GeniusEarnDeltaIndex
		ON #tmp_delta_geniusob (PolicySectionDetailCode,RIPolicySectionDetailCode,[Policy Number])

		update ep
			SET [CededPolicyName] = PolicyStuff.CededPolicyName ,
				[Policy Type] = PolicyStuff.[Policy Type] ,
				[Inception Date] = PolicyStuff.[Inception Date] ,
				[Policy Status] = PolicyStuff.[Policy Status] ,
				[Expiry Date] = PolicyStuff.[Expiry Date] ,
				[Product Group Name] = PolicyStuff.[Product Group Name] ,
				[Section Name] = PolicyStuff.[Section Name] ,
				[PUC] = PolicyStuff.PUC ,
				[PUC Code] = PolicyStuff.[PUC Code] ,
				[Policy Coverage Type Code] = PolicyStuff.[Policy Coverage Type Code] ,
				[Policy Coverage Type] = PolicyStuff.[Policy Coverage Type] ,
				[Broker Code] = PolicyStuff.[Broker Code] ,
				[Broker Name] = PolicyStuff.[Broker Name] ,
				[Assured Name] = PolicyStuff.[Assured Name] ,
				[Assured DBNumber] = PolicyStuff.[Assured DBNumber] ,
				[Assured Country] = PolicyStuff.[Assured Country] ,
				[Assured Region] = PolicyStuff.[Assured Region] ,
				[Assured State] = PolicyStuff.[Assured State] ,
				[Underwriter Name] = PolicyStuff.[Underwriter Name] ,
				[Reassured Name] = PolicyStuff.[Reassured Name] ,
				[Assured RPII Flag] = PolicyStuff.[Assured RPII Flag] ,
				[Broker RPII Flag] = PolicyStuff.[Broker RPII Flag] ,
				[Reassured RPII Flag] = PolicyStuff.[Reassured RPII Flag] ,
				[Occurrence Limit (USD)] = PolicyStuff.[Occurrence Limit (USD)] ,
				[Occurrence Part Of (USD)] = PolicyStuff.[Occurrence Part Of (USD)] ,
				[Occurrence Attachment (USD)] = PolicyStuff.[Occurrence Attachment (USD)] ,
				USBusinessType = PolicyStuff.US_BUSINESS_TYPE ,
				[BRKRGRP_NAME] = PolicyStuff.BRKRGRP_NAME ,
				[BRKRGRP_CD] = PolicyStuff.BRKRGRP_CD ,
				[PolicySource] = PolicyStuff.PolicySource ,
				ActuarialLOB =  CASE 
									WHEN EP.L01 IN ('AOZ','ASC','AHC') AND PolicyStuff.PolicySource='GENIUS' AND ISNULL(policystuff.AwwFlag,'N')='N' THEN ISNULL(ALM.actuariallob,'Uncoded')  COLLATE DATABASE_DEFAULT
									ELSE PolicyStuff.ActuarialLOB COLLATE DATABASE_DEFAULT
								END ,
				[AssuredNAICCode] = PolicyStuff.AssuredNAICCode ,
				[PolicySubProduct] = PolicyStuff.PolicySubProduct ,
				[EXP_DATE_GEN_WARRANTIES] = PolicyStuff.EXP_DATE_GEN_WARRANTIES ,
				[AwwFlag] = PolicyStuff.AwwFlag ,
				[MasterAffiliateFlag] = PolicyStuff.MasterAffiliateFlag ,
				[MasterPolicyNumber] = PolicyStuff.MasterPolicyNumber ,
				[AFFILIATE_BUSINESSTYPE] = PolicyStuff.AFFILIATE_BUSINESSTYPE , 
				[AFFILIATE_BUSINESSTYPE_NAME] = PolicyStuff.AFFILIATE_BUSINESSTYPE_NAME , 
				[AFFILIATE_BRANCH] = PolicyStuff.AFFILIATE_BRANCH , 
				[AFFILIATE_BRANCH_CD] = PolicyStuff.AFFILIATE_BRANCH_CD , 
				[AFFILIATE_BRANCH_NAME] = PolicyStuff.AFFILIATE_BRANCH_NAME , 
				[AFFILIATE_DEPT] = PolicyStuff.AFFILIATE_DEPT , 
				[AFFILIATE_DEPT_CD] = PolicyStuff.AFFILIATE_DEPT_CD , 
				[AFFILIATE_DEPT_NAME] = PolicyStuff.AFFILIATE_DEPT_NAME , 
				[AFFILIATE_BRCH_GROUP] = PolicyStuff.AFFILIATE_BRCH_GROUP , 
				[Affiliate_Branch_Group_CD] = PolicyStuff.Affiliate_Branch_Group_CD , 
				[AFFILIATE_BRANCH_GROUP_NAME] = PolicyStuff.AFFILIATE_BRANCH_GROUP_NAME , 
				[AFFILIATE_PLCY_LOB] = PolicyStuff.AFFILIATE_PLCY_LOB ,
				[AFFILIATE_PLCY_LOB_CD] = PolicyStuff.AFFILIATE_PLCY_LOB_CD , 
				[AFFILIATE_PLCY_LOB_NAME] = PolicyStuff.AFFILIATE_PLCY_LOB_NAME , 
				[AFFILIATE_GL_T1CODE] = PolicyStuff.AFFILIATE_GL_T1CODE ,
				[CededPolicyType] = PolicyStuff.CededPolicyType ,
				[YOA] = PolicyStuff.YOA
		  FROM AW_EDW.legacy.genius_earnings ep
		  inner join #tmp_delta_geniusob delta on ep.policysectiondetailcode = delta.policysectiondetailcode
												  AND ep.[Policy Number] = delta.[Policy Number]
												  AND ep.RIPolicySectionDetailCode = delta.RIPolicySectionDetailCode
		  inner join AW_EDW.legacy.genius_policy_details PolicyStuff ON ep.PolicySectionDetailCode = PolicyStuff.PolicySectionDetailCode
																	  AND ep.[Policy Number] = PolicyStuff.[Policy Number]
																	  AND ep.RIPolicySectionDetailCode = PolicyStuff.RIPolicySectionDetailCode
  		  OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.ActuarialLobMap ALM WHERE  ISNULL(NULLIF(ALM.L01,'%'),ISNULL(ep.L01,'ZZZ')) = ISNULL(ep.L01,'ZZZ') collate database_default
													and  isnull(NULLIF(ALM.L03,'%'),ISNULL(ep.l03,'ZZZ')) = isnull(ep.l03,'ZZZ') collate database_default
													and  isnull(NULLIF(ALM.l06,'%'),ISNULL(ep.L06,'ZZZ')) = isnull(ep.L06,'ZZZ') collate database_default
													and  isnull(NULLIF(ALM.TransactionBranchCode,'%'),ISNULL(ep.TransactionBranchCode,'')) = isnull(ep.TransactionBranchCode,'') collate database_default
													and  isnull(NULLIF(ALM.source_key,-1),2)    =2
						ORDER BY ALM.ActuarialLobMapId DESC  ) ALM


        UPDATE  AW_EDW.legacy.genius_earnings
        SET     TransactionASLOB = '111'
        WHERE   TransactionASLOB = '110' AND [Policy Coverage Type Code] = 'OCC'


        UPDATE  AW_EDW.legacy.genius_earnings
        SET     TransactionASLOB = '112'
        WHERE   TransactionASLOB = '110' AND [Policy Coverage Type Code] IN ( 'OCR', 'CM' )


        UPDATE  AW_EDW.legacy.genius_earnings
        SET     TransactionASLOB = '171'
        WHERE   TransactionASLOB = '170' AND [Policy Coverage Type Code] = 'OCC'


        UPDATE  AW_EDW.legacy.genius_earnings
        SET     TransactionASLOB = '172'
        WHERE   TransactionASLOB = '170' AND [Policy Coverage Type Code] IN ( 'OCR', 'CM' )


        UPDATE  AW_EDW.legacy.genius_earnings
        SET     TransactionASLOB = '181'
        WHERE   TransactionASLOB = '180' AND [Policy Coverage Type Code] = 'OCC'


        UPDATE  AW_EDW.legacy.genius_earnings
        SET     TransactionASLOB = '182'
        WHERE   TransactionASLOB = '180' AND [Policy Coverage Type Code] IN ( 'OCR', 'CM' )


        UPDATE  AW_EDW.legacy.genius_earnings
        SET     TransactionASLOB = '194'
        WHERE   TransactionASLOB = '190' AND [Policy Coverage Type Code] IN ( 'OCR', 'CM' )


	
-- update specific pol from B to S for 2010

        UPDATE  AW_EDW.legacy.genius_earnings
        SET     USBusinessType = 'Specialty'
        WHERE   [Policy Number] = 'P008501/002' AND TransactionBranchCode = 'boston'

-- update specific pol from X to B

        UPDATE  AW_EDW.legacy.genius_earnings
        SET     USBusinessType = 'Brokerage'
        WHERE   [Policy Number] = 'U003758459/001'

						
			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH

