import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import SilberSchatz.ch3.message.Channel;
import SilberSchatz.ch3.message.MessageQueue;
import SilberSchatz.ch11.Disk;
import SilberSchatz.ch11.JavaFileSystem;

public class VerificacaoSilberschatz {
    public static void main(String[] args) {
        Channel<String> fila = new MessageQueue<>();
        System.out.println("receive inicial: " + fila.receive());
        fila.send("A");
        fila.send("B");
        System.out.println("receive 1: " + fila.receive());
        System.out.println("receive 2: " + fila.receive());
        System.out.println("receive final: " + fila.receive());

        try {
            new JavaFileSystem().formatDisk(1000, 10);
            throw new AssertionError(
                    "formatDisk nao lancou a excecao esperada");
        } catch (RuntimeException e) {
            System.out.println("formatDisk: " + e.getMessage());
        }

        Disk disco = new Disk();
        byte[] escrito = new byte[Disk.BLOCK_SIZE];
        byte[] lido = new byte[Disk.BLOCK_SIZE];
        byte[] mensagem = "Teste de bloco Silberschatz"
                .getBytes(StandardCharsets.UTF_8);
        System.arraycopy(mensagem, 0, escrito, 0, mensagem.length);
        disco.write(5, escrito);
        disco.read(5, lido);
        boolean iguais = Arrays.equals(escrito, lido);
        System.out.println("bloco: 5; bytes: " + lido.length);
        System.out.println("conteudo: " + new String(lido, 0, mensagem.length,
                StandardCharsets.UTF_8));
        System.out.println("blocos iguais: " + iguais);
        if (!iguais) throw new AssertionError("Conteudo divergente");
        disco.stop(false);
    }
}
