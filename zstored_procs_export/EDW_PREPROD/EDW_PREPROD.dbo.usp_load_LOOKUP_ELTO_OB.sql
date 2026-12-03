-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_ELTO_OB



CREATE PROCEDURE [dbo].[usp_load_LOOKUP_ELTO_OB]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_ELTO_OB
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_ELTO_OB.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	**      05/19/2015	Tom Quinn		Ensure only current policy section is referenced
	**      05/28/2015	Tom Quinn		Fixed AssuredAddress column missing values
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

				-- OB ELTO
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_ELTO_OB;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_ELTO_OB
                SELECT DISTINCT
                        LEFT(ps.sSectionReference,
                             LEN(ps.sSectionReference) - 1) AS PolicyReference ,
                        LEFT(ps.sSectionReference, 7) AS PolicyStub ,
                        pol.dtPeriodFrom Inceptiondate ,
                        pol.dtPeriodTo ExpiryDate ,
                        CONVERT(DATETIME, NULL) AS MinInceptionDate ,
                        CONVERT(DATETIME, NULL) AS MinExpiryDate ,
                        ps.sSectionReference ,
                        ps.sTypeOfSection ,
                        ps.sSectionDescription ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN pss.sLegalName
                             ELSE assrd.sCompanyName
                        END AssuredLegalName ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN pss.sLegalName
                             ELSE ''
                        END SubsidiaryLegalName ,
                        ----- AssuredAddress
						   REPLACE(REPLACE(REPLACE(CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                                                     THEN ISNULL(pss.sAddressLine1,
                                                              'Uncoded')
                                                     ELSE ''
                                                END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                                                       THEN ISNULL(pss.sAddressLine2,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                                                       THEN ISNULL(pss.sTownCity,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                                                       THEN ISNULL(pss.sCountry,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                                                       THEN ISNULL(pss.sZip,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END, 'Uncoded,', ''),
                                        ', Uncoded', ''), ', , , , ', '') AS AssuredAddress ,
                        -----
                        REPLACE(REPLACE(REPLACE(CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                                                     THEN ISNULL(pss.sAddressLine1,
                                                              'Uncoded')
                                                     ELSE ''
                                                END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                                                       THEN ISNULL(pss.sAddressLine2,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                                                       THEN ISNULL(pss.sTownCity,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                                                       THEN ISNULL(pss.sCountry,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END + ', '
                                                + CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                                                       THEN ISNULL(pss.sZip,
                                                              'Uncoded')
                                                       ELSE ''
                                                  END, 'Uncoded,', ''),
                                        ', Uncoded', ''), ', , , , ', '') AS SubsidiaryAddress ,
						----
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN pss.sERNExempt
                             ELSE ''
                        END Assured_ERNExempt ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN pss.sERNExempt
                             ELSE ''
                        END Subsidiary_ERNExempt ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN CONVERT(VARCHAR(25), pss.sEmploymentNumber)
                             ELSE CONVERT(VARCHAR(25), '')
                        END Assured_EmployeeNumber ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN CONVERT(VARCHAR(25), pss.sEmploymentNumber)
                             ELSE CONVERT(VARCHAR(25), '')
                        END Subsidiary_EmployeeNumber ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN pss.sAddressLine1
                             ELSE ''
                        END AssuredAddressLine1 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN pss.sAddressLine2
                             ELSE ''
                        END AssuredAddressLine2 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN pss.sTownCity
                             ELSE ''
                        END AssuredAddressLine3 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN pss.sCountry
                             ELSE ''
                        END AssuredAddressLine4 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Assured'
                             THEN pss.sZip
                             ELSE ''
                        END AssuredAddressLine5 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN pss.sAddressLine1
                             ELSE ''
                        END SubsidiaryAddressLine1 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN pss.sAddressLine2
                             ELSE ''
                        END SubsidiaryAddressLine2 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN pss.sTownCity
                             ELSE ''
                        END SubsidiaryAddressLine3 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN pss.sCountry
                             ELSE ''
                        END SubsidiaryAddressLine4 ,
                        CASE WHEN pss.sAssuredSubsidiary = 'Subsidiary'
                             THEN pss.sZip
                             ELSE ''
                        END SubsidiaryAddressLine5 ,
                        pss.sAssuredSubsidiary AS NameInvolvement 
        
				---
                FROM    SRC_LLOYDS_DB.dbo.PolicySection ps
                        INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfSection ts ON ts.lTypeOfSectionKey = PS.lTypeOfSectionKey
                                                              AND ts.scode = 'C1T'
                        INNER JOIN SRC_LLOYDS_DB.dbo.PolicySectionSubsidiary pss ON pss.lPolicySectionKey = ps.lPolicySectionKey
                        INNER JOIN SRC_LLOYDS_DB.dbo.Subsidiary sss ON sss.lSubsidiaryKey = pss.lSubsidiaryKey
                        INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol ON ps.lPolicyKey = pol.lPolicyKey
                                                              AND ps.lPolicyActivityKey = pol.lActivePolicyActivityKey -- current version
                        LEFT OUTER JOIN ( SELECT    po.sPolicyReference ,
                                                    assrd.sCompanyName ,
							-- add status
                                                    ESM.sEntityStateMember
                                          FROM      SRC_LLOYDS_DB.dbo.PolicyFolder PF
                                                    INNER JOIN SRC_LLOYDS_DB.dbo.Policy PO ON PF.lPolicyFolderKey = PO.lPolicyFolderKey
                                                    INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PO.lActivePolicyActivityKey = PA.lPolicyActivityKey
                                                    INNER JOIN ( SELECT
                                                              LPolicySectionKey ,
                                                              lPolicyActivitykey ,
                                                              lTypeOfSectionKey ,
                                                              lPSTypeOfPeriodKey AS lTypeOfPeriodKey ,
                                                              lTypeOfCoverageKey ,
                                                              ROW_NUMBER() OVER ( PARTITION BY lpolicyActivitykey ORDER BY nSequence ASC ) AS SectionRowNum
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.PolicySection PSh
                                                              ) PS ON PA.lPolicyActivityKey = PS.lpolicyActivitykey
                                                    INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfSection ts ON ts.lTypeOfSectionKey = PS.lTypeOfSectionKey
                                                              AND ts.scode = 'C1T'
                                                    INNER JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PO.lActivePolicyActivityKey
                                                    INNER JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
                                                    JOIN SRC_LLOYDS_DB.dbo.Typeofreportinglayer TR ON PA.lTypeOfReportingLayerKey = TR.lTypeOfReportingLayerKey
                                                    LEFT JOIN SRC_LLOYDS_DB.dbo.Contact Leader1 ON PA.lLeaderContactKey = Leader1.lContactKey
                                                    LEFT JOIN SRC_LLOYDS_DB.dbo.Contact Leader2 ON PA.lLeader2ContactKey = Leader2.lContactKey
                                                    LEFT JOIN SRC_LLOYDS_DB.dbo.Contact assrd ON PA.lOriginalInsuredContactKey = assrd.lContactKey
                                          WHERE     EIS.lEntitykey = 611
                                                    AND TR.lTypeOfProductGroupKey <> 3 ---Filter out RI policies
                                                    AND ( SectionRowNum = 1
                                                          OR SectionRowNum IS NULL
                                                        )
                                        ) assrd ON assrd.sPolicyReference = LEFT(ps.sSectionReference,
                                                              LEN(ps.sSectionReference)
                                                              - 1) 
				-- risk codes
                        LEFT JOIN ( SELECT  lPolicySectionKey ,
                                            RiskCode
                                    FROM    ( SELECT    lPolicySectionKey ,
                                                        trc.scode AS RiskCode ,
                                                        ROW_NUMBER() OVER ( PARTITION BY lPolicySectionKey ORDER BY dSplitPC DESC, trc.scode ASC ) AS rownum
                                              FROM      SRC_LLOYDS_DB.dbo.PolicySectionRCCSplit PL
                                                        JOIN SRC_LLOYDS_DB.dbo.TypeOfRiskCode TRC ON pl.lTypeOfRCCKey = trc.lTypeofRiskCodeKey
                                            ) PolicySectionRCC
                                    WHERE   rownum = 1
                                  ) PL ON PL.lPolicySectionKey = PS.lPolicySectionKey
				-- get limits
                        LEFT OUTER JOIN ( SELECT    lkp.PolicyNumber ,
                                                    lkp.SectionReference ,
                                                    lkp.PolicyLimitCurrency ,
                                                    lkp.PolicyExcessOrig ,
                                                    lkp.RiskCode ,
                                                    CASE WHEN PolicyLimitCurrency <> 'GBP'
                                                         THEN ( PolicyExcessOrig
                                                              * fxtousd.exchangerate )
                                                              / gbpfx.exchangerate
                                                         ELSE PolicyExcessOrig
                                                    END AS PolicyExcessGBP
                                          FROM      EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                                                    INNER JOIN ( SELECT
                                                              isocode ,
                                                              exchangerate
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                              WHERE
                                                              ExchangeRateDate = '*CURRENT'
                                                              ) fxtousd ON fxtousd.isocode = PolicyLimitCurrency
                                                    INNER JOIN ( SELECT
                                                              isocode ,
                                                              exchangerate
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                              WHERE
                                                              ExchangeRateDate = '*CURRENT'
                                                              AND isocode = 'gbp'
                                                              ) gbpfx ON gbpfx.isocode = 'GBP'
                                          WHERE     RiskCode = 'W3'
                                        ) lkp ON lkp.SectionReference = ps.sSectionReference COLLATE Latin1_General_CI_AI
				-- filter out ELTO submission and void policy data
                WHERE   assrd.sEntityStateMember NOT IN ( 'Submission',
                                                          'Submission Data Entry',
                                                          'Submission Declined',
                                                          'Void' )
                        -- Filter Risk Code
                        AND PL.riskcode = 'W3'
						-- Filter GBP converted Excess amounts < 5m
                        AND CONVERT(DECIMAL(18, 2), lkp.PolicyExcessGBP) < 5000000
                ORDER BY 1 ,
                        pss.sAssuredSubsidiary


				-- updates
        UPDATE  lkp
        SET     MinInceptionDate = pst.MinInception ,
                MinExpiryDate = pst.MinExpiry
        FROM    EDW_PREPROD.dbo.LOOKUP_ELTO_OB lkp
                INNER JOIN ( SELECT PolicyStub ,
                                    MIN(inceptiondate) AS MinInception ,
                                    MIN(ExpiryDate) AS MinExpiry
                             FROM   EDW_PREPROD.dbo.LOOKUP_ELTO_OB
                             GROUP BY policystub
                           ) pst ON lkp.PolicyStub = pst.PolicyStub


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

