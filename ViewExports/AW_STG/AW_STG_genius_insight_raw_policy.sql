
CREATE VIEW [genius_insight].[raw_policy]
AS
    SELECT  MEMANU , -- [Master Number],
            MEMASE , -- [Master Sequence],
            MEMATI , -- [Master Title], 
            MEMADS , -- [Master Start Date], 
            MEMADE , -- [Master End Date], 
            MEMAMT , -- [Master Maintenance Status],    	           
            MESSCD , -- [Master Status Code], 
            MAMAPC , -- [Master Product Code], 
            MEPRCO , -- [Product Code]
            MAMAPS , -- [Master Product Sequence], 
            MEKPSQ , -- [Product Sequence],
            MEMAI1 , -- [Master Internal Status 1], 
            MEMAI2 , -- [Master Internal Status 2],
            MAMANG , -- [Master Narrative Group Code],
            MENRGU , -- [Narrative Group Code],
            MEICDT , -- [Inception Date], 
            MEUWYR , -- [Underwriting Year], 
            MEOGIC , -- [Orginal Inception Date],
            MEEKDT , -- [Expiry Date], 
            MEMAWD , -- [Written Date], 
            MEINTM , -- [Inception Time], 
            MEEXTM , -- [Expiry Time], 
            MEPORF , -- [Master Reference], 
            MEMASN , -- [Master Slip Number], 
            MEMJCD , -- [Master Major Type Code], 
            MEMNCD , -- [Master Minor Type Code], 
            MEMAIT , -- [Internal Master Type], 
            MEPNSN , -- [Assured Name Code], 
            MEBRNC , -- [Broker Name Code], 
            MEDPCD , -- [Department Code], 
            MEMABN , -- [Branch Name Code], 
            MEMAA1 , -- [Master 1st Area Code], 
            MEMAA2 , -- [Master 2nd Area Code], 
            MEMAA3 , -- [Master 3rd Area Code], 
            MECYOR , -- [Country of Origin], 
            MEMAC1 , -- [Master Class 1 Code], 
            MEMAT1 , -- [Master Class 2 Code], 
            MESRPC , -- [Share %], 
            MEBLCD , -- [Basis of Line], 
            MEMARQ , -- [Retain Quote Flag], 
            MEMA1W , -- [Mast Fg1 value List Code], 
            MEMA1V , -- [Master Flag 1], 
            MEMA2W , -- [Mast Fg2 value List Code],
            MEMA2V , -- [Master Flag 2],
            MEMA3W , -- [Mast Fg3 value List Code],
            MEMA3V , -- [Master Flag 3], 
            MEPCFG , -- [Parent/Child Flag], 
            MECNCD , -- [Company Name Code], 
            MEDTLU , -- [Date Last Updated], 
            MEMALU , -- [User Last Updated], 
            MEMAP1 , -- [Master Processing Flag 1], 
            MEMAP2 , -- [Master Processing Flag 2], 
            MEMAP3 , -- [Master Processing Flag 3],                       
            MEMAP4 , -- [ISYS/Genius Policy], 
            MEMAS1 , -- [Security Type One], 
            MEMAS2 , -- [Security Field One], 
            MEMAS3 , -- [Security Type Two],                       
            MEMAS4 , -- [Security Field Two], 
            MEMAIO , -- [Inwards/Outwards Flag], 
            MEMASK , -- [Skeleton Risk Flag], 
            MEMAAU , -- [Authorise?],                
            MEMAST , -- [Endorsement Status],       
            MEMARW , -- [Renewal Status],    
            MEMAPR , -- [Printed?],   
            MEMACT , -- [Committed?],    
            MEMANR , -- [New/Renewal Business Flag],    
            MEMARM , -- [Related Master Number], 
            MEMARS , -- [Related Master Sequence], 
            MELMNO , -- [Link Master Number], 
            MELMSQ , -- [Link Master Sequence], 
            MAMAEO , -- [Master Endorsement Number]
            MEEDNO , -- [Endorsement Number]            
            edw_staging.dbo.udfOconv(MYEDD1) as dtGeneralWarrantyExpiryDate,
            s.source_key
    FROM    AW_SRC.[genius_insight].ZUMADF00_Master zuma
            CROSS JOIN ( SELECT TOP 1
                                source_key
                         FROM   INSIGHT.dbo.sources
                         WHERE  source_name = 'genius'
                       ) AS s
            INNER JOIN AW_SRC.[genius_insight].ZUMEDF00_MasterEndorsement zume ON zuma.MAMANU = zume.MEMANU
                                                              AND zuma.mamase = zume.memase
			LEFT OUTER JOIN src_genius_db.dbo.ZUSKDF00_Section sec 
				ON zuma.MAMANU = sec.SKMANU 
				AND zuma.MAMASE = sec.SKMASE

			LEFT OUTER JOIN src_genius_db.dbo.ZUSFDF00_SectionDetail secd
				ON sec.SKMANU = secd.SFMANU AND sec.SKMASE = secd.SFMASE AND sec.SKRKRS = secd.SFRKRS

			LEFT OUTER JOIN src_genius_db.dbo.ZUCODF00_Coverage cov
				ON secd.SFMANU = cov.COMANU 
				AND secd.SFMASE = cov.COMASE 
				AND secd.SFRKRS = cov.CORKRS 
				AND secd.SFSDSQ = cov.COSDSQ

			LEFT OUTER JOIN src_genius_db.dbo.ZUM0DF00 ced 
				ON cov.COMANU = ced.M0MANU 
				AND cov.COMASE = ced.M0MASE 
				AND cov.CORKRS = ced.M0RKRS 
				AND cov.COSDSQ = ced.M0SDSQ 
				AND cov.COCVSQ = ced.M0CVSQ

			LEFT OUTER JOIN src_genius_db.dbo.ZUMYDF00 ext 
				ON ced.M0EDSG = ext.MYEDSG

			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				ON attp.PLCY_NBR = MAPORF collate Latin1_General_CI_AI 
				
    WHERE   ZUME.MEMAPD = 0
		


