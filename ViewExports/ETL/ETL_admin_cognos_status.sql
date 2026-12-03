CREATE VIEW [admin].[cognos_status]
AS 
  SELECT * FROM OPENQUERY([dw-tap], 'SELECT  Datasources.Name AS data_source_name ,
        objnm.NAME AS connection_name ,
        dconns.CONNECTSTR connection_string
        ,case when charindex('','',dconns.CONNECTSTR) <>0 
        then SUBSTRING(dconns.CONNECTSTR,CHARINDEX(''Data SOURCE'',dconns.CONNECTSTR)+12,CHARINDEX('','',dconns.CONNECTSTR)-CHARINDEX(''Data SOURCE'',dconns.CONNECTSTR)-12) 
        else SUBSTRING(dconns.CONNECTSTR,CHARINDEX(''Data Source'',dconns.CONNECTSTR)+12,CHARINDEX('';'',dconns.CONNECTSTR,CHARINDEX(''Data SOURCE'',dconns.CONNECTSTR))-CHARINDEX(''Data SOURCE'',dconns.CONNECTSTR)-12) 
        end
        as server_name,
        case when charindex (''Integrated Security=SSPI'',dconns.connectstr) <>0 then ''Y'' else ''N'' end as pass_through_enabled,
        case when charindex (''URL=jdbc'',dconns.connectstr) <>0 then ''Y'' else ''N'' end as jdbc_enabled
FROM    COGNOS12_CS.dbo.CMOBJPROPS52 dconns
        INNER
JOIN COGNOS12_CS.dbo.CMOBJNAMES objnm ON dconns.CMID = objnm.CMID
        INNER
JOIN ( SELECT   dconns.CMID ,
                cmobj.CLASSID ,
                cmobj.PCMID ,
                objnm.NAME
       FROM     COGNOS12_CS.dbo.CMOBJPROPS52 dconns
                INNER JOIN COGNOS12_CS.dbo.CMOBJECTS cmobj ON dconns.CMID = cmobj.CMID
                                              AND cmobj.CLASSID = 9
                INNER
JOIN COGNOS12_CS.dbo.CMOBJNAMES objnm ON cmobj.PCMID = objnm.CMID
     ) DataSources ON Datasources.CMID = dconns.CMID
and Datasources.Name not in (
''test AWNJPDATASQL01'',
''Genius CUI'',
''test AWNJPDATASQL01'',
''UWOps_Landing'',
''Genius CUI'')
	 '
	 )

--GO
