#!/usr/bin/env bash


#arquivo ".txt" contendo todas as consultas e resultados
RELATORIO="relatorio_disponibilidade.txt"

#função para criar cabeçalho
cabecalho() {
	clear
	echo -e "======================================================="
       	echo -e "          DISPONIBILIDADE DE SITES E REDES        "
	echo -e "======================================================="
}

#função que inicializa o arquivo de texto se não existir e o seu cabeçalho
inicializar_relatorio() {
	if [ ! -f "$RELATORIO" ]; then
	echo "=======================================================" > "$RELATORIO"
	echo "          RELATÓRIO DE DISPONIBILIDADE DE REDE         " >> "$RELATORIO"
	echo "=======================================================" >> "$RELATORIO"
	fi
}

#função para efeito visual de carregamento
carregando() {
	local pid=$1
	echo -n "Processando "
	while kill -0 "$pid" 2>/dev/null; do
	echo -n "."
	sleep 0.5
	done
	echo -e "\n"
}


#verificação via ping
testar_ping() {
	cabecalho
	echo -e ": TESTE DE LATÊNCIA (PING)\n"
	read -p "Digite o IP ou domínio (ex: 8.8.8.8 ou google.com): " alvo

	if [ -z "$alvo" ]; then
	echo -e "\n[ERRO] A URL não pode ser vazia."
	read -p "Pressione [Enter] para continuar..."
	return
	fi

	#execução do ping em background
	ping -c 4 "$alvo" > tmp_ping.txt 2>&1 &
	pid_ping=$!
	carregando $pid_ping

	#captura dos resultados
	if wait $pid_ping; then

	echo -e "ONLINE: O host está respondendo normalmente."

	#escrita da estrutura do relatorio
	{
		echo "-------------------------------------------------------"
		echo "DATA/HORA : $(date '+%d/%m/%Y %H:%M:%S')"
		echo "MÉTODO    : ICMP (Ping)"
		echo "ALVO      : $alvo"
		echo "STATUS    : ONLINE"
		echo "-------------------------------------------------------"
	} >> "$RELATORIO"
	else
	echo -e "OFFLINE: Não foi possível contactar o host."
	echo -e "Motivo: Tempo limite esgotado ou o endereço inválido.\n"

	{
	echo "-------------------------------------------------------"
	echo "DATA/HORA : $(date '+%d/%m/%Y %H:%M:%S')"
	echo "MÉTODO    : ICMP (Ping)"
	echo "ALVO      : $alvo"
	echo "STATUS    : OFFLINE / INALCANÇÁVEL"
	echo "-------------------------------------------------------"
	} >> "$RELATORIO"
	fi
	rm -f tmp_ping.txt
	echo -e "Os dados foram indexados em: $RELATORIO"
	read -p "Pressione [Enter] para voltar ao menu..."
}

#verificação via http
testar_http() {
	cabecalho
	echo -e ": TESTE DE PROTOCOLO WEB (HTTP/HTTPS)\n"
	read -p "Digite a URL do site (ex: github.com): " alvo

	if [ -z "$alvo" ]; then
	echo -e "\n[ERRO] A URL não pode ser vazia."
	read -p "Pressione [Enter] para continuar..."
	return
	fi

	#correção automática de protocolo caso o usuário esquecer
	if [[ ! "$alvo" =~ ^http:// ]] && [[ ! "$alvo" =~ ^https:// ]]; then
		alvo="https://$alvo"
	fi

	#rodar o curl em background para o efeito visual
	curl -s -o /dev/null -w "%{http_code}" --connect-timeout 6 "$alvo" > tmp_http.txt 2>&1 &
	pid_http=$!
	carregando $pid_http

	codigo_http=$(cat tmp_http.txt)
	rm -f tmp_http.txt


	echo "-------------------------------------------------------" >> "$RELATORIO"
	echo "DATA/HORA : $(date '+%d/%m/%Y %H:%M:%S')" >> "$RELATORIO"
	echo "MÉTODO    : HTTP/HTTPS (Curl)" >> "$RELATORIO"
	echo "ALVO      : $alvo" >> "$RELATORIO"

	#avaliação do codigo retornado
	case $codigo_http in
	200|301|302|401|403)
	echo -e "SUCESSO: O site está no ar!"
	echo "STATUS : ONLINE" >> "$RELATORIO"
	;;
	*)
	echo -e "ERRO: O site não está no ar! ou "
	echo "STATUS : FORA DO AR OU INEXISTENTE" >> "$RELATORIO"
	;;
esac
	echo "-------------------------------------------------------" >> "$RELATORIO"

	echo -e "\nOs dados foram indexados em: $RELATORIO"
	read -p "Pressione [Enter] para voltar ao menu..."
}

#menu principal interativo
inicializar_relatorio

while true; do
	clear
	echo -e "======================================================="
	echo -e "                DIAGNÓSTICO DE REDES                   "
	echo -e "======================================================="
	echo -e " [1] Verificar Conectividade (Ping/ICMP)"
	echo -e " [2] Verificar Status de Aplicação (HTTP/Web)"
	echo -e " [3] Exibir Relatório Atual ($RELATORIO)"
	echo -e " [4] Sair do Programa"
	echo -e "======================================================="
	read -p "Selecione uma opção válida (1-4): " opcao

	case $opcao in
	1) testar_ping ;;
	2) testar_http ;;
	3) 
		clear
		echo -e "=== EXIBINDO ARQUIVO DE LOG: $RELATORIO ===\n"
		if [ -f "$RELATORIO" ]; then
			cat "$RELATORIO"
		else
			echo -e "Nenhum registro encontrado ainda."
		fi
		read -p "Pressione [Enter] para voltar ao menu..."
	;;
	4) 
		echo -e "\nFinalizando aplicação de diagnóstico"
		exit 0
	;;
	*)
		echo -e "Opção invalida, aguarde e tente novamente"
		sleep 3;
	;;
	esac
done

