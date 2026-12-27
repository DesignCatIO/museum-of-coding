<?php

declare(strict_types=1);

namespace Summa;

use DomainException;

require_once __DIR__ . '/Expression.php';

final readonly class Receipt
{
    public function __construct(
        public string $source,
        public Angle $mode,
        public ?float $previous,
        public float $value,
    ) {}

    public function total(): string
    {
        return sprintf('%.12g', $this->value);
    }
}

final class Sheet
{
    public const CAPACITY = 20;

    public private(set) Angle $mode = Angle::DEG;
    public private(set) string $source = '';
    public private(set) ?Receipt $committed = null;
    public private(set) ?float $answer = null;
    public private(set) ?string $error = null;

    /** @var list<Receipt> Newest first */
    public private(set) array $receipts = [];

    // Freeze the value of Ans for a recalled expression, including subsequent edits.
    private ?Receipt $recalled = null;

    public function edit(string $text): void
    {
        if ($this->committed !== null && str_starts_with($text, $this->source) && $text !== $this->source) {
            $suffix = substr($text, strlen($this->source));
            $text = preg_match('/^[-+*\/^!×÷−]/u', $suffix) ? "Ans$suffix" : $suffix;
            $this->recalled = null;
        }
        if ($text === '') {
            $this->recalled = null;
        }
        $this->source = $text;
        $this->committed = null;
        $this->error = null;
    }

    public function changeMode(Angle $mode): void
    {
        $this->mode = $mode;
        $this->committed = null;
        $this->error = null;
    }

    public function submit(): void
    {
        if ($this->committed !== null) {
            return;
        }
        $context = $this->recalled !== null ? $this->recalled->previous : $this->answer;
        try {
            $value = Expression::calculate($this->source, $this->mode, $context);
        } catch (DomainException $e) {
            $this->error = $e->getMessage();
            return;
        }
        $receipt = new Receipt($this->source, $this->mode, $context, $value);
        $this->answer = $value;
        $this->committed = $receipt;
        $this->error = null;
        $this->recalled = null;
        array_unshift($this->receipts, $receipt);
        if (count($this->receipts) > self::CAPACITY) {
            array_pop($this->receipts);
        }
    }

    public function recall(int $index): void
    {
        $receipt = $this->receipts[$index];
        $this->source = $receipt->source;
        $this->changeMode($receipt->mode);
        $this->recalled = $receipt;
    }

    public function clearReceipts(): void
    {
        $this->receipts = [];
    }
}
