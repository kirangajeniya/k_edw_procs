-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RS_Direct_RIAttachments_Staging


CREATE PROCEDURE [SSIS].[usp_LLYDS_RS_Direct_RIAttachments_Staging]

AS

    BEGIN

		/**********************************************************************************************************
		SP Name:usp_LLYDS_RS_Direct_RIAttachments_Staging
		Parameters: None			
		Purpose:	Populate Written RI Attachments for LLoyds Direct Policies
		Created By: rmotiani
		Created On: 07/24/2009
		Modified by:
		rmotiani 06/20/2011: Added fix for PropRIReserves and FacRIReserves
		Currently OB has  a bug where the PropRIResrve amounts and the FACRIReserve amounts do not get apportioned
		based on the CessionPercentage. Refer HD# INC0052493
		This code should be removed once SI fixes this bug at its end
		*********************************************************************************************************/

        SET NOCOUNT ON

        BEGIN TRY

            TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS;

                WITH    CTE_RS_DIRECT_RIATTACHMENTS
                          AS ( SELECT   CEDED_MSTR_PLCY_OID = RI.SectionDetailCode ,
                                        DIRECT_MSTR_PLCY_OID = Direct.SectionDetailCode ,
                                        TRANSACTION_DATE = profile.r3_d_periodfr ,
                                        PolicyCode = Direct.PolicyCode ,
                                        Attach_Seq = REPLICATE('0',
                                                              3
                                                              - LEN(CONVERT(VARCHAR, profile.r3_n_seq)))
                                        + CONVERT(VARCHAR, profile.r3_n_seq) ,
                                        Attach_ST_DT = profile.r3_d_periodfr ,
                                        Attach_END_DT = profile.r3_d_periodto ,
                                        END_DT1 = profile.r3_d_periodto ,
                                        InactiveFlag = 'N' ,
                                        CESS_PER = CONVERT(NUMERIC(18, 8), profile.r3_p_ceded) ,
                                        r3_n_omr = profile.r3_n_omr ,
                                        lPolicySectionKey = Direct.lPolicySectionKey ,
                                        CededPolicyNumber = profile.r3_r_uwref ,
                                        DirectSectionNumber = Direct.sSectionReference ,
                                        DirectPolicyNumber = DirectPolicy.PolicyReferenceID ,
                                        AssuredCountryCode = DirectPolicy.HQ_Country ,
                                        AssuredCountryName = DirectPolicy.HQ_CountryName ,---should populate in Policy to reduce join
                                        RiskType = 2 ,--Treaty,
                                        lOriginalPolicySectionKey = PS.lOriginalPolicySectionKey ,
                                        CededPolicyType = 2 ,
                                        FAC_CESS_PER = 0 ,
                                        FAC_COMM_PER = 0 , 
										CAST(NULL AS VARCHAR(10)) AS fac_original_currency,
										CAST(0 AS numeric(15,8)) as fac_order_percentage,
										CAST(0 AS money) as fac_premium,
										CAST(0 AS numeric(15,8)) AS fac_signed_line_percentage,
										CAST(NULL AS SMALLINT ) AS lcurrencykey
                               FROM     SRC_LLOYDS_DB.dbo.r4_1_profile profile
                               -- ******** Tom Quinn 2013-12-13 Temp fix
                               -- remove this code
                                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON profile.i3_n_2_uwdata_key = PS.lPolicySectionKey
                               -- and add this to get latest version only
                                --JOIN (select PSx.* from SRC_LLOYDS_DB.dbo.PolicySection PSx inner join SRC_LLOYDS_DB.dbo.PolicyActivity PA 
                                --         on psx.lPolicyActivityKey = pa.lPolicyActivityKey and pa.blatestversion = -1 ) PS ON profile.i3_n_2_uwdata_key = PS.lPolicySectionKey
                               -- ******** end of fix
                                        JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS Direct ON PS.lOriginalPolicySectionKey = Direct.lOriginalPolicySectionKey
                                        JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS DirectPolicy ON Direct.lPolicyKey = DirectPolicy.lPolicyKey
                                        JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI RI ON profile.r3_n_omr = RI.lPolicySectionKey

                               UNION ALL

				/**************************************
				For Fac Policies
				**************************************/

                               SELECT   CEDED_MSTR_PLCY_OID = RI.SectionDetailCode ,
                                        DIRECT_MSTR_PLCY_OID = Direct.SectionDetailCode ,
                                        TRANSACTION_DATE = RV.periodfr ,
                                        PolicyCode = Direct.PolicyCode ,
                                        Attach_Seq = REPLICATE('0',
                                                              3
                                                              - LEN(CONVERT(VARCHAR, 1)))
                                        + CONVERT(VARCHAR, 1) ,---1 for now. Ask Tom regarding this
                                        Attach_ST_DT = RV.periodfr ,
                                        Attach_END_DT = RV.periodto ,
                                        END_DT1 = RV.periodto ,
                                        InactiveFlag = 'N' ,
                                        CESS_PER = CASE WHEN SectionPremium100 = 0.00 THEN 0.00 ELSE 
										CONVERT(NUMERIC(18, 8), ( ( RV.ord
                                                              * Prem )
                                                              / ( SectionPremium100 ) )) end,
                                        r3_n_omr = RV.r3_n_omr ,
                                        lPolicySectionKey = Direct.lPolicySectionKey ,
                                        CededPolicyNumber = RV.uwref ,
                                        DirectSectionNumber = Direct.sSectionReference ,
                                        DirectPolicyNumber = DirectPolicy.PolicyReferenceID ,
                                        AssuredCountryCode = DirectPolicy.HQ_Country ,
                                        AssuredCountryName = DirectPolicy.HQ_CountryName ,
                                        RiskType = 1 ,--Treaty,---fac policy
                                        lOriginalPolicySectionKey = Direct.lOriginalPolicySectionKey ,
                                        CededPolicyType = 1 ,
                                        FAC_CESS_PER = 0 ,
                                        FAC_COMM_PER = CASE WHEN ISNULL(rv.orcpct, 0) = 0
                                                            THEN ISNULL(rv.commpct, 0)
                                                            ELSE rv.orcpct
                                                       END,
										RV.prm_ccy AS fac_original_currency,
										rv.ord,
										rv.Prem,
										ISNULL( ps.dActualSignedLinePC,ps.dActualEstimatedLinePC ) AS fac_signed_line_percentage ,
																				c.lcurrencykey										
                               FROM     SRC_LLOYDS_DB.dbo.ri_risks_resume_view RV
                                        JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS Direct ON Direct.sSectionReference = RV.i3_r_uwref
                                        JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI RI ON RV.r3_n_omr = RI.lPolicySectionKey
										JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS DirectPolicy ON Direct.lPolicyKey = DirectPolicy.lPolicyKey    
										JOIN SRC_LLOYDS_DB..PolicySection ps ON DirectPolicy.lPolicyActivityKey = ps.lPolicyActivityKey
										JOIN SRC_LLOYDS_DB..Currency c ON rv.prm_ccy = c.SCCY 
										--WHERE  DirectPolicy.PolicyReferenceID = 'P01096B11A'  
										                        
                             )
                INSERT  INTO EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS
                        ( CEDED_MSTR_PLCY_OID ,
                          DIRECT_MSTR_PLCY_OID ,
                          TRANSACTION_DATE ,
                          PolicyCode ,
                          Attach_Seq ,
                          Attach_ST_DT ,
                          Attach_END_DT ,
                          END_DT1 ,
                          InactiveFlag ,
                          CESS_PER ,
                          r3_n_omr ,
                          lPolicySectionKey ,
                          CededPolicyNumber ,
                          DirectSectionNumber ,
                          DirectPolicyNumber ,
                          AssuredCountryCode ,
                          AssuredCountryName ,
                          RiskType ,
                          lOriginalPolicySectionKey ,
                          CededPolicyType ,
                          FAC_CESS_PER ,
                          FAC_COMM_PER , 
						  fac_original_currency,
						  fac_order_percentage,
						  fac_premium,
						  fac_signed_line_percentage,
						  lcurrencykey
                )
                        SELECT 
                                CEDED_MSTR_PLCY_OID ,
                                DIRECT_MSTR_PLCY_OID ,
                                MAX(TRANSACTION_DATE) AS TRANSACTION_DATE ,
                                PolicyCode ,
                                Attach_Seq ,
                                MAX(Attach_ST_DT) AS Attach_ST_DT,
                                MAX(Attach_END_DT) AS Attach_END_DT ,
                                MAX(END_DT1) AS END_DT1  ,
                                InactiveFlag ,
                                CESS_PER ,
                                r3_n_omr ,
                                lPolicySectionKey ,
                                CededPolicyNumber ,
                                DirectSectionNumber ,
                                DirectPolicyNumber ,
                                AssuredCountryCode ,
                                AssuredCountryName ,
                                RiskType ,
                                lOriginalPolicySectionKey ,
                                CededPolicyType ,
                                FAC_CESS_PER ,
                                FAC_COMM_PER, 
						  		fac_original_currency,
						  fac_order_percentage,
						  fac_premium,
						  fac_signed_line_percentage,
						  lcurrencykey
                        FROM    CTE_RS_DIRECT_RIATTACHMENTS
                        WHERE   CESS_PER <> 0----put this condition for now. Investigate why we are getting 0%
						--AND ((lpolicysectionkey in (6534,6532) AND transaction_date = '2013-03-01 00:00:00.000') OR (lpolicysectionkey NOT IN (6534,6532) ))
						
GROUP BY                                 CEDED_MSTR_PLCY_OID ,
                                DIRECT_MSTR_PLCY_OID ,
                                --TRANSACTION_DATE ,
                                PolicyCode ,
                                Attach_Seq ,
                                --Attach_ST_DT ,
                                InactiveFlag ,
                                CESS_PER ,
                                r3_n_omr ,
                                lPolicySectionKey ,
                                CededPolicyNumber ,
                                DirectSectionNumber ,
                                DirectPolicyNumber ,
                                AssuredCountryCode ,
                                AssuredCountryName ,
                                RiskType ,
                                lOriginalPolicySectionKey ,
                                CededPolicyType ,
                                FAC_CESS_PER ,
                                FAC_COMM_PER, 
						  		fac_original_currency,
						  fac_order_percentage,
						  fac_premium,
						  fac_signed_line_percentage,
						  lcurrencykey


			/******************************
			Determine risks that are both treaty and fac types
			******************************/

            UPDATE  attach
            SET     RiskType = 3
            FROM    EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS attach
            WHERE   EXISTS ( SELECT 1
                             FROM   EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS attach1
                             WHERE  attach1.loriginalpolicysectionkey = attach.loriginalpolicysectionkey
                                    AND attach1.cededpolicyType <> attach.cededpolicyType )


								
            UPDATE  ATT
            SET     
					FAC_CESS_PER = FAC.FAC_CESS_PER ,
                    FAC_COMM_PER = FAC.FAC_COMM_PER ,
					fac_original_currency = fac.fac_original_currency,
					fac_premium_amount = fac.fac_premium_amount,
					lcurrencykey = fac.lcurrencykey
            FROM    EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS ATT
                    JOIN ( SELECT   lOriginalPolicySectionKey ,
									(fac_signed_line_percentage / 100.00 ) * (fac_order_percentage / 100.00) * fac_premium
									as fac_premium_amount,
                                    (((fac_signed_line_percentage / 100.00 ) * (fac_order_percentage / 100.00) * fac_premium ) / (dTotalRatedPremium100 * (fac_signed_line_percentage / 100 ))) * 100
									as fac_cess_per,
									FAC_COMM_PER,
									fac_original_currency ,
									lcurrencykey
									FROM     EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS a
									LEFT JOIN SRC_LLOYDS_DB..PolicyLiability pl ON a.lPolicySectionKey = pl.lPolicySectionKey AND a.lcurrencykey = pl.lLiabilityPremiumCcyKey
                           WHERE    CededPolicyType = 1
                                    AND RiskType = 3
                         ) FAC ON ATT.lOriginalPolicySectionKey = FAC.lOriginalPolicySectionKey
            WHERE   ATT.CededPolicyType = 2
                    AND ATT.RiskType = 3 


   UPDATE  ATT
            SET     
					CESS_PER = FAC.FAC_CESS_PER ,
                    fac_premium_amount = fac.fac_premium_amount
            FROM    EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS ATT
                    JOIN ( SELECT   lOriginalPolicySectionKey ,
									(fac_signed_line_percentage / 100.00 ) * (fac_order_percentage / 100.00) * fac_premium
									as fac_premium_amount,
                                    (((fac_signed_line_percentage / 100.00 ) * (fac_order_percentage / 100.00) * fac_premium ) / (dTotalRatedPremium100 * (fac_signed_line_percentage / 100 ))) * 100
									as fac_cess_per,
									FAC_COMM_PER,
									fac_original_currency 
									FROM     EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS a
									LEFT JOIN SRC_LLOYDS_DB..PolicyLiability pl ON a.lPolicySectionKey = pl.lPolicySectionKey AND a.lcurrencykey = pl.lLiabilityPremiumCcyKey
                           WHERE    CededPolicyType = 1
                                    AND RiskType = 3
                         ) FAC ON ATT.lOriginalPolicySectionKey = FAC.lOriginalPolicySectionKey
            WHERE   ATT.CededPolicyType = 1
                    AND ATT.RiskType = 3 

			/***************************
			rmotiani 06/20/2011: Added fix for PropRIReserves and FacRIReserves
			PropRI Reserves fix,dFacRIReserveOrigShare,dFacRIReserveOrigShare
			This is a temporary fix and should be removed once SI fixes this issue
			****************************/

            UPDATE  CM
            SET     dFacRIReserveOrigShare = dTotalReserveMovementOrigShare
                    * RI.FacCessionPercentage / 100 ,
                    dPropRIReserveOrigShare = dTotalReserveMovementOrigShare
                    * ( 1 - ( RI.FacCessionPercentage / 100 ) )
                    * ( RI.PropCessionPercentage ) / 100 ,
                    dFacRIReserveSettShare = dTotalReserveMovementSettShare
                    * RI.FacCessionPercentage / 100 ,
                    dPropRIReserveSettShare = dTotalReserveMovementSettShare
                    * ( 1 - ( RI.FacCessionPercentage / 100 ) )
                    * ( RI.PropCessionPercentage ) / 100
            FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    JOIN ClaimSection CS ON CS.lClaimSectionKey = CM.lClaimSectionKey
                    JOIN PolicySection PS ON PS.lPolicySectionKey = CS.lPolicySectionKey
                    JOIN ( SELECT   lOriginalPolicySectionKey ,
                                    SUM(CESS_PER) AS PropCessionPercentage ,
                                    SUM(FAC_CESS_PER) AS FacCessionPercentage
                           FROM     EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS
                           WHERE    CededPolicyType = 2
                           GROUP BY lOriginalPolicySectionKey
                         ) RI ON RI.lOriginalPolicySectionKey = PS.lOriginalPolicySectionKey

        END TRY

        BEGIN CATCH
            EXEC etl.dbo.usp_SSIS_Raise_Error_Message ''
        END CATCH

        SET NOCOUNT OFF

    END
