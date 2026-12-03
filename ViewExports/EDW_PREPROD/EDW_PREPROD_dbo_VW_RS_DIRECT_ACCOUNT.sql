
CREATE VIEW [dbo].[VW_RS_DIRECT_ACCOUNT]
AS


SELECT  '$NOOID' AS DAY_NOID ,
                  COALESCE(RIA.BE_ID,MAP_POLICY_CEDED.BE_ID) CEDED_MSTR_PLCY_REPAIRED_OID ,
                  COALESCE(RIA.PLCY_SECT_CD,MAP_POLICY_CEDED.PLCY_SECT_CD, 'x') CEDED_PLCY_SECT_CD ,
                  COALESCE(RIA.MSTR_PLCY_CD,MAP_POLICY_CEDED.MSTR_PLCY_CD, 'x') CEDED_MSTR_PLCY_CD ,
                  COALESCE(MAP_POLICY_CEDED.PLCY_NBR, RIA.PLCY_NBR, 'x') COLLATE SQL_Latin1_General_CP1_CI_AS [CEDED_PLCY_NBR2] ,
                  COALESCE(RIA.EXP__1 , MAP_POLICY_CEDED.EXP__1) CededPolicyExpiryDate ,
                  COALESCE(RIA.INCEPT__1 , MAP_POLICY_CEDED.INCEPT__1) CededPolicyInceptionDate ,
                  Participant.PART_CD ,
                  Participant.PART_NAME ,
                  RS_Direct_Account.*
          FROM    [EDW_PREPROD].WHSUSR.RS_Direct_Account AS RS_Direct_Account
                  WITH ( NOLOCK )
                  LEFT OUTER JOIN [EDW_PREPROD].DBO.MAP_POLICY_RI AS MAP_POLICY_CEDED
                  WITH ( NOLOCK )
                       ON ( MAP_POLICY_CEDED.BE_ID = RS_Direct_Account.CEDED_MSTR_PLCY_OID
					   --AND RS_Direct_Account.CEDED_MSTR_PLCY_OID <> '9033237'
                          )
                  LEFT OUTER JOIN (  SELECT  MAP_POLICY_CEDED_RIA.BE_ID ,
                                                MAP_POLICY_CEDED_RIA.PLCY_SECT_CD ,
                                                MAP_POLICY_CEDED_RIA.MSTR_PLCY_CD ,
                                                MAP_POLICY_CEDED_RIA.PLCY_NBR ,
                                                MAP_POLICY_CEDED_RIA.EXP__1 ,
                                                MAP_POLICY_CEDED_RIA.INCEPT__1 ,
                                                MAP_POLICY_direct.BE_ID DIRECT_MSTR_PLCY_OID
                                        FROM    [EDW_PREPROD].DBO.MAP_POLICY_RI AS MAP_POLICY_CEDED_RIA WITH ( NOLOCK )
                                                LEFT OUTER JOIN [EDW_PREPROD].WHSUSR.RS_Direct_RIAttachments RIA WITH ( NOLOCK )
                                                              ON MAP_POLICY_CEDED_RIA.BE_ID = RIA.CEDED_MSTR_PLCY_OID 															 
                                                LEFT OUTER JOIN [EDW_PREPROD].DBO.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT WITH ( NOLOCK )
                                                              ON RIA.DIRECT_MSTR_PLCY_OID = MAP_POLICY_direct.PLCY_SECT_DET

									) RIA
                    ON RS_Direct_Account.CEDED_MSTR_PLCY_OID = '9033237'
                       AND RS_Direct_Account.GROSS_RI_OID <> '486622'
                       AND RS_Direct_Account.TRANS_REF1 = RIA.PLCY_NBR
                       AND RS_Direct_Account.DIRECT_MSTR_PLCY_OID = RIA.DIRECT_MSTR_PLCY_OID
                  LEFT OUTER JOIN [EDW_PREPROD].DBO.MAP_PARTICIPANT_EDW Participant
                  WITH ( NOLOCK )
                       ON PARTICIPANT.BE_ID = RS_Direct_Account.PART_OID 					
					         
          

