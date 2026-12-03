

CREATE VIEW [dbo].[vw_DIS_SG_008_FGEN]
AS
  
    SELECT  
		 --CASE WHEN LTRIM(RTRIM(p.IUWP1_ACC_CD)) = '' OR p.IUWP1_ACC_CD IS NULL THEN 'Uncoded' ELSE 'FSG' + IUWP1_ACC_CD END COLLATE Latin1_General_CI_AI  AS AgentCode					 
		 CASE WHEN LTRIM(RTRIM(p.IUWP1_ACC_CD)) = '' OR p.IUWP1_ACC_CD IS NULL THEN 'Uncoded' ELSE IUWP1_ACC_CD END COLLATE Latin1_General_CI_AI  AS AgentCode                              
		,party.FULL_NAME  COLLATE Latin1_General_CI_AI AS AgentName
		,p.IUWP1_POL_NO  COLLATE Latin1_General_CI_AI AS Policy 		
		--,CASE WHEN LTRIM(RTRIM(p.IUWP1_CLI_CD)) = '' OR p.IUWP1_CLI_CD IS NULL THEN 'Uncoded' ELSE 'FSG' + IUWP1_CLI_CD END COLLATE Latin1_General_CI_AI  AS  Insured	      
        ,CASE WHEN LTRIM(RTRIM(ins.FULL_NAME)) = '' OR ins.FULL_NAME IS NULL THEN 'Uncoded' ELSE ins.FULL_NAME END COLLATE Latin1_General_CI_AI  AS  Insured         
		,lob.SectionName  COLLATE Latin1_General_CI_AI as PolType		
		,lob.ClassName  COLLATE Latin1_General_CI_AI AS Class
		,dateadd(day,p.IUWP1_ICP_DT,convert(date,'31-12-1799' ,103)) AS InceptionDate 					
		,dateadd(day,p.IUWP1_EXP_DT,convert(date,'31-12-1799' ,103)) AS ExpiryDate      					 		
		,CASE WHEN RIGHT(p.IUWP1_POL_NO,1) = '0' THEN 'New' ELSE 'Renewal' END  COLLATE Latin1_General_CI_AI AS NewRenewal
		,t.IUWPI_GPREM AS GWP      
		,dateadd(day,p.IUWP1_ISS_DT,convert(date,'31-12-1799' ,103)) AS Entrydate       
		,p.IUWP1_PRM_CUR  COLLATE Latin1_General_CI_AI AS OriginalCurrencyCode
		--,LEFT(trn_d.kalido_join_date, 7)  COLLATE Latin1_General_CI_AI AS AccountingPeriod
		,REPLACE(LEFT(trn_d.kalido_join_date, 7), 'M', '/')  COLLATE Latin1_General_CI_AI AS AccountingPeriod
		,u.user_name  COLLATE Latin1_General_CI_AI AS UWName
		,party.FULL_NAME  COLLATE Latin1_General_CI_AI AS BrokerContact
		,dateadd(day,p.IUWP1_ISS_DT,convert(date,'31-12-1799' ,103)) AS WrittenDate                        
		,dateadd(day,p.IUWP1_ENTRY_DT,convert(date,'31-12-1799' ,103)) AS AuthorisedDate 		
		,u.user_name  COLLATE Latin1_General_CI_AI AS AuthorisedByName
		,p.IUWP1_POL_ENDT_NO  COLLATE Latin1_General_CI_AI AS EndorsementNumber 
		--,party.FULL_NAME  COLLATE Latin1_General_CI_AI AS ExecutiveResponsible
		,u.user_name  COLLATE Latin1_General_CI_AI AS ExecutiveResponsible
		,CASE WHEN p.IUWP1_BR_CD = 'SG' THEN 'AWAC Singapore' WHEN p.IUWP1_BR_CD = 'HK' THEN 'AWAC Hong Kong' END  COLLATE Latin1_General_CI_AI AS BranchName                     
		,dateadd(day,p.IUWP1_ACC_DT,convert(date,'31-12-1799' ,103)) AS date_booked
		,pln.IAXMC_CD_DC  COLLATE Latin1_General_CI_AI AS plan_type
		,ISNULL(CASE WHEN party.role = 'AG' THEN agent.SERV_AGENT WHEN party.ROLE = 'AO' THEN agency.ORG_CODE WHEN party.ROLE NOT IN ('AG','AO') THEN 'Uncoded' END, 'Uncoded')  COLLATE Latin1_General_CI_AI AS broker_type_code
	    ,ISNULL(CASE WHEN party.role = 'AG' THEN agent_code.IAXMC_CD_DC WHEN party.ROLE = 'AO' THEN agency_code.IAXMC_CD_DC WHEN party.ROLE NOT IN ('AG','AO') THEN 'Uncoded' END, 'Uncoded')  COLLATE Latin1_General_CI_AI AS broker_type		  
	
	FROM 
		AW_SRC.FGEN_SG.IUMPL1A AS p WITH (NOLOCK)  			
		LEFT OUTER JOIN (SELECT DISTINCT IUWPI_POL_NO, IUWPI_POL_ENDT_NO, IUWPI_GPREM, IUWPI_NETPREM FROM AW_SRC.FGEN_SG.IUMPLIT AS t WITH (NOLOCK) WHERE t.IUWPI_GPREM > 0) AS t ON t.IUWPI_POL_NO = p.IUWP1_POL_NO AND t.IUWPI_POL_ENDT_NO = p.IUWP1_POL_ENDT_NO 
		LEFT OUTER JOIN ETL.dbo.day trn_d ON dateadd(day,p.IUWP1_ENTRY_DT,convert(date,'31-12-1799' ,103)) = trn_d.sql_date		
		LEFT OUTER JOIN AW_SRC.FGEN_SG.IDM_U_USER u WITH (NOLOCK) ON p.IUWP1_ENTRY_OPR = u.USER_ID		
		LEFT OUTER JOIN (SELECT DISTINCT IUWP2_POL_NO, IUWP2_POL_ENDT_NO, CLASS_CODE, IUWP2_COVER_CD FROM AW_SRC.FGEN_SG.IUMPL2I WITH (NOLOCK)) AS sd ON sd.IUWP2_POL_NO=p.IUWP1_POL_NO AND sd.IUWP2_POL_ENDT_NO=p.IUWP1_POL_ENDT_NO
		LEFT OUTER JOIN DM_DataStandard.fgen.map_fgen_lob lob ON lob.ClassCode = sd.CLASS_CODE AND lob.source_key = 9
		LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY party ON party.PARTYID = p.IUWP1_ACC_CD
		LEFT OUTER JOIN AW_SRC.FGEN_SG.IAXMMCCD pln ON pln.IAXMC_CD = sd.IUWP2_COVER_CD AND pln.IAXMC_TP = 'COVR'
		LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY_INTRM_HIST AS agent  WITH (NOLOCK) ON agent.PARTYID = p.IUWP1_ACC_CD AND agent.SCN = ( SELECT MAX(SCN) FROM AW_SRC.FGEN_SG.PARTY_INTRM_HIST agent2 WHERE agent2.PARTYID = agent.PARTYID)
		LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY_CORP_HIST AS agency  WITH (NOLOCK) ON agency.PARTYID = p.IUWP1_ACC_CD AND agency.SCN = ( SELECT MAX(SCN) FROM AW_SRC.FGEN_SG.PARTY_CORP_HIST agency2 WHERE agency2.PARTYID = agency.PARTYID)
		LEFT OUTER JOIN AW_SRC.FGEN_SG.IAXMMCCD AS agent_code WITH (NOLOCK) ON agent_code.IAXMC_CD = agent.SERV_AGENT  AND agent_code.IAXMC_TP = 'CHTP'	
		LEFT OUTER JOIN AW_SRC.FGEN_SG.IAXMMCCD AS agency_code WITH (NOLOCK) ON agency_code.IAXMC_CD = agency.ORG_CODE  AND agency_code.IAXMC_TP = 'CHTP'		
		LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY AS ins ON ins.PARTYID = p.IUWP1_CLI_CD

	WHERE 
		t.IUWPI_GPREM IS NOT NULL


